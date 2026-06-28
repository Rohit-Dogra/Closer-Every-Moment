import 'dart:math' as math;

import 'package:flutter/material.dart';

/// In-app gesture unlock: rough ♥ opens "chat", circle opens "map".
class GestureUnlockSheet extends StatefulWidget {
  const GestureUnlockSheet({super.key});

  @override
  State<GestureUnlockSheet> createState() => _GestureUnlockSheetState();
}

class _GestureUnlockSheetState extends State<GestureUnlockSheet> {
  final List<Offset> _points = [];
  String? _msg;

  void _reset() {
    setState(() {
      _points.clear();
      _msg = null;
    });
  }

  double _pathLength() {
    double len = 0;
    for (var i = 1; i < _points.length; i++) {
      len += (_points[i] - _points[i - 1]).distance;
    }
    return len;
  }

  bool _looksLikeCircle() {
    if (_points.length < 20) return false;
    final first = _points.first;
    final last = _points.last;
    if ((first - last).distance > 40) return false;
    double minX = 1e9, minY = 1e9, maxX = -1e9, maxY = -1e9;
    for (final p in _points) {
      minX = math.min(minX, p.dx);
      minY = math.min(minY, p.dy);
      maxX = math.max(maxX, p.dx);
      maxY = math.max(maxY, p.dy);
    }
    final w = maxX - minX;
    final h = maxY - minY;
    if (w < 60 || h < 60) return false;
    final ratio = w / h;
    return ratio > 0.75 && ratio < 1.35 && _pathLength() > 2.2 * math.max(w, h);
  }

  bool _looksLikeHeart() {
    if (_points.length < 30) return false;
    int bumps = 0;
    for (var i = 2; i < _points.length - 2; i++) {
      final a = _points[i - 2];
      final b = _points[i];
      final c = _points[i + 2];
      final v1 = b - a;
      final v2 = c - b;
      final ab = math.atan2(v1.dy, v1.dx);
      final bc = math.atan2(v2.dy, v2.dx);
      var turn = (bc - ab).abs();
      if (turn > math.pi) turn = 2 * math.pi - turn;
      if (turn > 1.8) bumps++;
    }
    return bumps >= 4 && _pathLength() > 120;
  }

  void _onPanEnd() {
    if (_looksLikeHeart()) {
      setState(() => _msg = 'Heart detected → open chat (wire to your chat route)');
    } else if (_looksLikeCircle()) {
      setState(() => _msg = 'Circle detected → open live location');
    } else {
      setState(() => _msg = 'Try a round heart bump or a closed circle.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: 360,
        child: Column(
          children: [
            const ListTile(
              title: Text('Gesture unlock'),
              subtitle: Text('Draw ♥ for chat · draw ○ for location'),
            ),
            Expanded(
              child: GestureDetector(
                onPanStart: (d) => setState(() => _points.add(d.localPosition)),
                onPanUpdate: (d) => setState(() => _points.add(d.localPosition)),
                onPanEnd: (_) => _onPanEnd(),
                child: CustomPaint(
                  painter: _StrokePainter(_points),
                  child: Container(color: Colors.white10),
                ),
              ),
            ),
            if (_msg != null) Text(_msg!, textAlign: TextAlign.center),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: _reset, child: const Text('Clear')),
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.points);
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = Colors.deepPurpleAccent
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) => oldDelegate.points != points;
}
