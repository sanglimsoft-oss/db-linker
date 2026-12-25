import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../theme/app_sizes.dart';

/// Displays a simple bar chart for a numeric column in table data.
class ChartView extends StatefulWidget {
  final List<Map<String, dynamic>> rows;
  final List<String> numericColumns;

  const ChartView({
    super.key,
    required this.rows,
    required this.numericColumns,
  });

  @override
  State<ChartView> createState() => _ChartViewState();
}

class _ChartViewState extends State<ChartView> {
  late String _selectedColumn;

  @override
  void initState() {
    super.initState();
    _selectedColumn = widget.numericColumns.first;
  }

  List<double> _getValues() {
    return widget.rows
        .map((r) => r[_selectedColumn])
        .where((v) => v != null)
        .map((v) => (v as num).toDouble())
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.numericColumns.isEmpty) {
      return Center(
        child: Text(
          tr('chart_no_numeric'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
      );
    }

    final values = _getValues();
    if (values.isEmpty) {
      return Center(child: Text(tr('no_data')));
    }

    return Column(
      children: [
        // Column selector
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Text(
                '${tr('column')}: ',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: widget.numericColumns.map((col) {
                      final isSelected = col == _selectedColumn;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            col,
                            style: const TextStyle(fontSize: AppSizes.text12),
                          ),
                          selected: isSelected,
                          onSelected: (_) =>
                              setState(() => _selectedColumn = col),
                          visualDensity: VisualDensity.compact,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Stats row
        _StatsRow(values: values),
        // Bar chart
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _BarChart(values: values, columnName: _selectedColumn),
          ),
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  final List<double> values;
  const _StatsRow({required this.values});

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final avg = values.reduce((a, b) => a + b) / values.length;
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.outline,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _Stat(label: 'Min', value: _fmt(min), style: style),
          _Stat(label: 'Avg', value: _fmt(avg), style: style),
          _Stat(label: 'Max', value: _fmt(max), style: style),
          _Stat(label: 'Count', value: '${values.length}', style: style),
        ],
      ),
    );
  }

  String _fmt(double v) {
    if (v == v.truncateToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle? style;
  const _Stat({required this.label, required this.value, this.style});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(label, style: style),
      ],
    );
  }
}

class _BarChart extends StatelessWidget {
  final List<double> values;
  final String columnName;

  const _BarChart({required this.values, required this.columnName});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final gridColor = Theme.of(
      context,
    ).colorScheme.outlineVariant.withValues(alpha: 0.3);

    // Build histogram buckets (max 20 bars)
    final buckets = _buildHistogram(
      values,
      bucketCount: min(values.length, 20),
    );
    if (buckets.isEmpty) return const SizedBox.shrink();

    return CustomPaint(
      painter: _BarChartPainter(
        buckets: buckets,
        barColor: color,
        gridColor: gridColor,
        labelColor: Theme.of(context).colorScheme.outline,
      ),
      child: const SizedBox.expand(),
    );
  }

  List<_Bucket> _buildHistogram(
    List<double> values, {
    required int bucketCount,
  }) {
    if (values.isEmpty || bucketCount <= 0) return [];
    final minVal = values.reduce((a, b) => a < b ? a : b);
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    if (minVal == maxVal) {
      return [_Bucket(label: _fmt(minVal), count: values.length)];
    }

    final step = (maxVal - minVal) / bucketCount;
    final counts = List<int>.filled(bucketCount, 0);
    for (final v in values) {
      int idx = ((v - minVal) / step).floor();
      if (idx >= bucketCount) idx = bucketCount - 1;
      counts[idx]++;
    }

    return List.generate(
      bucketCount,
      (i) => _Bucket(label: _fmt(minVal + i * step), count: counts[i]),
    );
  }

  String _fmt(double v) {
    if (v == v.truncateToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(1);
  }
}

class _Bucket {
  final String label;
  final int count;
  _Bucket({required this.label, required this.count});

  @override
  bool operator ==(Object other) =>
      other is _Bucket && other.label == label && other.count == count;

  @override
  int get hashCode => Object.hash(label, count);
}

class _BarChartPainter extends CustomPainter {
  final List<_Bucket> buckets;
  final Color barColor;
  final Color gridColor;
  final Color labelColor;

  _BarChartPainter({
    required this.buckets,
    required this.barColor,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;

    const paddingLeft = 40.0;
    const paddingBottom = 32.0;
    const paddingTop = 12.0;
    const paddingRight = 8.0;

    final chartWidth = size.width - paddingLeft - paddingRight;
    final chartHeight = size.height - paddingBottom - paddingTop;

    final maxCount = buckets.map((b) => b.count).reduce(max);
    if (maxCount == 0) return;

    final barWidth = chartWidth / buckets.length;
    final barPaint = Paint()..color = barColor;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final labelPainter = TextPainter(textDirection: TextDirection.ltr);

    // Draw horizontal grid lines (4 lines)
    for (int i = 0; i <= 4; i++) {
      final y = paddingTop + chartHeight - (chartHeight * i / 4);
      canvas.drawLine(
        Offset(paddingLeft, y),
        Offset(size.width - paddingRight, y),
        gridPaint,
      );
      // Y-axis labels
      final count = (maxCount * i / 4).round();
      labelPainter.text = TextSpan(
        text: count.toString(),
        style: TextStyle(fontSize: AppSizes.text9, color: labelColor),
      );
      labelPainter.layout();
      labelPainter.paint(
        canvas,
        Offset(
          paddingLeft - labelPainter.width - 4,
          y - labelPainter.height / 2,
        ),
      );
    }

    // Draw bars
    for (int i = 0; i < buckets.length; i++) {
      final bucket = buckets[i];
      final barHeight = chartHeight * bucket.count / maxCount;
      final left = paddingLeft + i * barWidth + barWidth * 0.1;
      final top = paddingTop + chartHeight - barHeight;
      final right = left + barWidth * 0.8;
      final bottom = paddingTop + chartHeight;

      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(left, top, right, bottom),
          topLeft: const Radius.circular(AppSizes.corner3),
          topRight: const Radius.circular(AppSizes.corner3),
        ),
        barPaint,
      );

      // X-axis label (show every Nth label to avoid overlap)
      final showLabel =
          buckets.length <= 8 ||
          i % (buckets.length ~/ 6 + 1) == 0 ||
          i == buckets.length - 1;
      if (showLabel) {
        labelPainter.text = TextSpan(
          text: bucket.label,
          style: TextStyle(fontSize: AppSizes.text9, color: labelColor),
        );
        labelPainter.layout(maxWidth: barWidth * 1.5);
        labelPainter.paint(
          canvas,
          Offset(left + (barWidth * 0.8 - labelPainter.width) / 2, bottom + 4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter old) =>
      !listEquals(old.buckets, buckets) || old.barColor != barColor;
}
