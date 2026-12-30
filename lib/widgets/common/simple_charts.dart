import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';

/// Clean donut chart for Present (Green), Absent (Red), Leave (Yellow/Amber)
class AttendanceDonutChart extends StatelessWidget {
  final int present;
  final int absent;
  final int leave;
  final double size;
  final double strokeWidth;
  final String? centerLabel;

  const AttendanceDonutChart({
    Key? key,
    required this.present,
    required this.absent,
    required this.leave,
    this.size = 100,
    this.strokeWidth = 14,
    this.centerLabel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _DonutChartPainter(
              present: present,
              absent: absent,
              leave: leave,
              strokeWidth: strokeWidth,
            ),
          ),
          if (centerLabel != null)
            Text(
              centerLabel!,
              style: TextStyle(
                fontSize: size * 0.17,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
        ],
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final int present;
  final int absent;
  final int leave;
  final double strokeWidth;

  _DonutChartPainter({
    required this.present,
    required this.absent,
    required this.leave,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = present + absent + leave;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..color = AppColors.borderGrey
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    if (total <= 0) return;

    double startAngle = -math.pi / 2;
    final segments = [
      (present, AppColors.successGreen),
      (absent, AppColors.primaryRed),
      (leave, AppColors.warningAmber),
    ];

    for (final seg in segments) {
      if (seg.$1 <= 0) continue;
      final sweepAngle = (seg.$1 / total) * 2 * math.pi;
      final paint = Paint()
        ..color = seg.$2
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.present != present ||
        oldDelegate.absent != absent ||
        oldDelegate.leave != leave;
  }
}

/// Clean circular progress ring for Results percentage
class PercentageRingChart extends StatelessWidget {
  final double percentage;
  final double size;
  final double strokeWidth;
  final Color progressColor;

  const PercentageRingChart({
    Key? key,
    required this.percentage,
    this.size = 100,
    this.strokeWidth = 10,
    this.progressColor = AppColors.successGreen,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              percentage: percentage.clamp(0.0, 100.0),
              strokeWidth: strokeWidth,
              progressColor: progressColor,
            ),
          ),
          Text(
            '${percentage.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: size * 0.18,
              fontWeight: FontWeight.w800,
              color: progressColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double percentage;
  final double strokeWidth;
  final Color progressColor;

  _RingPainter({
    required this.percentage,
    required this.strokeWidth,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = AppColors.borderGrey
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (percentage <= 0) return;

    final sweepAngle = (percentage / 100.0) * 2 * math.pi;
    final activePaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, activePaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.percentage != percentage ||
        oldDelegate.progressColor != progressColor;
  }
}

class BarChartItem {
  final String label;
  final double percentage;
  final String? valueText;

  const BarChartItem({
    required this.label,
    required this.percentage,
    this.valueText,
  });
}

/// Clean, readable vertical bar chart matching the Subject Wise and Test Wise Result screenshots
class ResultBarChart extends StatelessWidget {
  final List<BarChartItem> items;
  final double height;

  const ResultBarChart({
    Key? key,
    required this.items,
    this.height = 220,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text(
            'No exam data available',
            style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Y-Axis Labels
              SizedBox(
                width: 34,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: const [
                    Text('100', style: TextStyle(fontSize: 10, color: AppColors.secondaryText)),
                    Text('80', style: TextStyle(fontSize: 10, color: AppColors.secondaryText)),
                    Text('60', style: TextStyle(fontSize: 10, color: AppColors.secondaryText)),
                    Text('40', style: TextStyle(fontSize: 10, color: AppColors.secondaryText)),
                    Text('20', style: TextStyle(fontSize: 10, color: AppColors.secondaryText)),
                    Text('0', style: TextStyle(fontSize: 10, color: AppColors.secondaryText)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Bars Area
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final maxBarHeight = constraints.maxHeight - 28;
                    return Stack(
                      children: [
                        // Horizontal Grid Lines
                        Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(
                            6,
                            (_) => Container(
                              height: 1,
                              color: AppColors.borderGrey.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                        // Bars Row
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: items.map((item) {
                            final clamped = item.percentage.clamp(0.0, 100.0);
                            final barH = (clamped / 100.0) * maxBarHeight;
                            final isPass = clamped >= 50.0;
                            final barColor = isPass ? AppColors.darkNavy : AppColors.primaryRed;

                            return Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    item.valueText ?? '${clamped.toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: barColor,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Container(
                                    width: items.length <= 4 ? 26 : 18,
                                    height: math.max(barH, 4.0),
                                    decoration: BoxDecoration(
                                      color: barColor,
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // X-Axis Labels Row
        Padding(
          padding: const EdgeInsets.only(left: 42),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: items.map((item) {
              return Expanded(
                child: Text(
                  item.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        // Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _legendDot(AppColors.darkNavy, 'Pass (50%+)'),
            const SizedBox(width: 18),
            _legendDot(AppColors.primaryRed, 'Needs Improvement (<50%)'),
          ],
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.secondaryText, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
