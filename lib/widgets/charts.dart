import 'package:flutter/material.dart';

String _fmtNum(double v, int decimals) => v.toStringAsFixed(decimals);

class LineChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final Color color;
  final double height;
  final double? minY;
  final double? maxY;
  final int decimals;
  final int gridCount;

  const LineChart({
    super.key,
    required this.values,
    required this.labels,
    required this.color,
    this.height = 180,
    this.minY,
    this.maxY,
    this.decimals = 1,
    this.gridCount = 4,
  });

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const _Empty();
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _LinePainter(values, labels, color, cs.onSurfaceVariant, cs.outlineVariant,
            minY, maxY, decimals, gridCount),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text('Henüz veri yok', style: TextStyle(color: Theme.of(context).hintColor)),
        ),
      );
}

void _text(Canvas c, String t, Offset o, Color col, {double size = 11, bool center = false, bool right = false}) {
  final tp = TextPainter(
    text: TextSpan(text: t, style: TextStyle(color: col, fontSize: size)),
    textDirection: TextDirection.ltr,
  )..layout();
  var dx = o.dx;
  if (center) dx -= tp.width / 2;
  if (right) dx -= tp.width;
  tp.paint(c, Offset(dx, o.dy - tp.height / 2));
}

class _LinePainter extends CustomPainter {
  final List<double> v;
  final List<String> labels;
  final Color color;
  final Color textColor;
  final Color gridColor;
  final double? minY;
  final double? maxY;
  final int decimals;
  final int gridCount;

  _LinePainter(this.v, this.labels, this.color, this.textColor, this.gridColor, this.minY, this.maxY,
      this.decimals, this.gridCount);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 40.0, right = 10.0, top = 10.0, bottom = 22.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    var lo = minY ?? v.reduce((a, b) => a < b ? a : b);
    var hi = maxY ?? v.reduce((a, b) => a > b ? a : b);
    if (minY == null && maxY == null) {
      final pad = (hi - lo).abs() < 0.0001 ? 1.0 : (hi - lo) * 0.15;
      lo -= pad;
      hi += pad;
    } else if ((hi - lo).abs() < 0.0001) {
      hi = lo + 1;
    }
    final grid = Paint()
      ..color = gridColor.withOpacity(0.6)
      ..strokeWidth = 1;
    for (var i = 0; i <= gridCount; i++) {
      final y = top + h - h * i / gridCount;
      canvas.drawLine(Offset(left, y), Offset(left + w, y), grid);
      _text(canvas, _fmtNum(lo + (hi - lo) * i / gridCount, decimals), Offset(left - 6, y), textColor,
          right: true);
    }
    double xAt(int i) => v.length == 1 ? left + w / 2 : left + w * i / (v.length - 1);
    double yAt(double val) => top + h - h * ((val - lo) / (hi - lo));
    final line = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final p = Offset(xAt(i), yAt(v[i]));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, line);
    final dot = Paint()..color = color;
    for (var i = 0; i < v.length; i++) {
      canvas.drawCircle(Offset(xAt(i), yAt(v[i])), v.length > 30 ? 2 : 4, dot);
    }
    if (labels.isNotEmpty) {
      _text(canvas, labels.first, Offset(left, size.height - 8), textColor);
      if (labels.length > 1) {
        _text(canvas, labels.last, Offset(left + w, size.height - 8), textColor, right: true);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => true;
}

class BarChart extends StatelessWidget {
  final List<int> values;
  final List<String> labels;
  final Color color;
  final double height;

  const BarChart({super.key, required this.values, required this.labels, required this.color, this.height = 160});

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty || values.every((e) => e == 0)) return const _Empty();
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BarPainter(values, labels, color, cs.onSurfaceVariant, cs.outlineVariant)),
    );
  }
}

class _BarPainter extends CustomPainter {
  final List<int> v;
  final List<String> labels;
  final Color color;
  final Color textColor;
  final Color gridColor;
  _BarPainter(this.v, this.labels, this.color, this.textColor, this.gridColor);

  @override
  void paint(Canvas canvas, Size size) {
    const top = 16.0, bottom = 22.0;
    final h = size.height - top - bottom;
    final maxV = v.reduce((a, b) => a > b ? a : b).clamp(1, 1000000).toInt();
    final n = v.length;
    final slot = size.width / n;
    final bw = slot * 0.55;
    canvas.drawLine(Offset(0, top + h), Offset(size.width, top + h), Paint()..color = gridColor);
    final paint = Paint()..color = color;
    for (var i = 0; i < n; i++) {
      final bh = h * v[i] / maxV;
      final x = slot * i + (slot - bw) / 2;
      if (v[i] > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, top + h - bh, bw, bh), const Radius.circular(6)),
          paint,
        );
        _text(canvas, '${v[i]}', Offset(x + bw / 2, top + h - bh - 8), textColor, center: true);
      }
      if (i < labels.length) {
        _text(canvas, labels[i], Offset(x + bw / 2, size.height - 8), textColor, size: 10, center: true);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) => true;
}
