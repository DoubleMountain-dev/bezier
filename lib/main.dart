import 'package:flutter/material.dart';

void main() => runApp(const BezierApp());

class BezierApp extends StatelessWidget {
  const BezierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cubic Bézier',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7F77DD)),
        useMaterial3: true,
      ),
      home: const BezierPage(),
    );
  }
}

class BezierPage extends StatefulWidget {
  const BezierPage({super.key});

  @override
  State<BezierPage> createState() => _BezierPageState();
}

class _BezierPageState extends State<BezierPage> {
  // Control points as fractions of canvas size (0..1)
  // Will be converted to actual offsets in the painter
  List<Offset> points = [
    const Offset(0.12, 0.75),  // P0 anchor
    const Offset(0.33, 0.15),  // P1 control
    const Offset(0.67, 0.15),  // P2 control
    const Offset(0.88, 0.75),  // P3 anchor
  ];

  int? _draggingIndex;
  Size _canvasSize = Size.zero;

  static const _anchorColor   = Color(0xFF7F77DD);
  static const _controlColor  = Color(0xFF1D9E75);
  static const _curveColor    = Color(0xFF7F77DD);
  static const _armColor      = Color(0xFFAAAAAA);

  static const _anchorRadius  = 12.0;
  static const _controlRadius = 10.0;
  static const _hitRadius     = 28.0;

  Offset _toCanvas(Offset frac) =>
      Offset(frac.dx * _canvasSize.width, frac.dy * _canvasSize.height);

  Offset _toFrac(Offset canvas) => Offset(
    (canvas.dx / _canvasSize.width).clamp(0.02, 0.98),
    (canvas.dy / _canvasSize.height).clamp(0.02, 0.98),
  );

  int? _hitTest(Offset pos) {
    for (int i = points.length - 1; i >= 0; i--) {
      if ((_toCanvas(points[i]) - pos).distance < _hitRadius) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4F0),
      appBar: AppBar(
        title: const Text('Cubic Bézier curve'),
        backgroundColor: const Color(0xFFF5F4F0),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Canvas
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
                  return GestureDetector(
                    onPanStart: (d) {
                      setState(() => _draggingIndex = _hitTest(d.localPosition));
                    },
                    onPanUpdate: (d) {
                      if (_draggingIndex == null) return;
                      setState(() {
                        points[_draggingIndex!] = _toFrac(d.localPosition);
                      });
                    },
                    onPanEnd: (_) => setState(() => _draggingIndex = null),
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _BezierPainter(
                        points: points.map(_toCanvas).toList(),
                        draggingIndex: _draggingIndex,
                        anchorColor: _anchorColor,
                        controlColor: _controlColor,
                        curveColor: _curveColor,
                        armColor: _armColor,
                        anchorRadius: _anchorRadius,
                        controlRadius: _controlRadius,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            // Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _legendDot(_anchorColor),
                const SizedBox(width: 6),
                const Text('Anchor  ', style: TextStyle(fontSize: 13, color: Color(0xFF666666))),
                _legendDot(_controlColor),
                const SizedBox(width: 6),
                const Text('Control point', style: TextStyle(fontSize: 13, color: Color(0xFF666666))),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'B(t) = (1−t)³·P0 + 3(1−t)²t·P1 + 3(1−t)t²·P2 + t³·P3',
              style: TextStyle(
                fontSize: 12,
                fontFamily: 'monospace',
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color) => Container(
    width: 12, height: 12,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _BezierPainter extends CustomPainter {
  final List<Offset> points;
  final int? draggingIndex;
  final Color anchorColor, controlColor, curveColor, armColor;
  final double anchorRadius, controlRadius;

  _BezierPainter({
    required this.points,
    required this.draggingIndex,
    required this.anchorColor,
    required this.controlColor,
    required this.curveColor,
    required this.armColor,
    required this.anchorRadius,
    required this.controlRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawGrid(canvas, size);
    _drawArms(canvas);
    _drawCurve(canvas);
    _drawPoints(canvas);
  }

  void _drawGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE0DED8)
      ..strokeWidth = 0.5;
    const step = 60.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _drawArms(Canvas canvas) {
    final paint = Paint()
      ..color = armColor
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    // Dashed line helper
    void dashedLine(Offset a, Offset b) {
      const dashLen = 6.0, gapLen = 4.0;
      final total = (b - a).distance;
      final dir = (b - a) / total;
      double pos = 0;
      while (pos < total) {
        final end = (pos + dashLen).clamp(0.0, total);
        canvas.drawLine(a + dir * pos, a + dir * end, paint);
        pos += dashLen + gapLen;
      }
    }

    dashedLine(points[0], points[1]);
    dashedLine(points[3], points[2]);
  }

  void _drawCurve(Canvas canvas) {
    final paint = Paint()
      ..color = curveColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(points[0].dx, points[0].dy)
      ..cubicTo(
        points[1].dx, points[1].dy,
        points[2].dx, points[2].dy,
        points[3].dx, points[3].dy,
      );
    canvas.drawPath(path, paint);
  }

  void _drawPoints(Canvas canvas) {
    final labels = ['P0', 'P1', 'P2', 'P3'];
    final isAnchor = [true, false, false, true];

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final color = isAnchor[i] ? anchorColor : controlColor;
      final r = isAnchor[i] ? anchorRadius : controlRadius;
      final scale = (draggingIndex == i) ? 1.25 : 1.0;
      final radius = r * scale;

      // Shadow when dragging
      if (draggingIndex == i) {
        canvas.drawCircle(
          p, radius + 4,
          Paint()..color = color.withOpacity(0.2),
        );
      }

      canvas.drawCircle(p, radius, Paint()..color = color);
      canvas.drawCircle(
        p, radius,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );

      // Label
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: const Color(0xFF444444),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p + Offset(-tp.width / 2, -radius - 18));
    }
  }

  @override
  bool shouldRepaint(_BezierPainter old) => true;
}