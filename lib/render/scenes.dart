/// 程序化场景背景绘制：村庄 / 山道 / 幽谷 / 黑风洞（虚拟坐标系 400 x 640）
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/game_data.dart';

const double kMapW = 400;
const double kMapH = 640;

void _sky(Canvas c, Size size, List<Color> colors) {
  final rect = Rect.fromLTWH(0, 0, size.width, size.height);
  c.drawRect(rect, Paint()..shader = LinearGradient(colors: colors).createShader(rect));
}

void _mountains(Canvas c, Size size, {double yRatio = .35, Color col = const Color(0xFF2E3A52)}) {
  final path = Path()..moveTo(0, size.height * yRatio);
  final rnd = math.Random(7);
  var x = 0.0;
  while (x < size.width) {
    final w = 40 + rnd.nextDouble() * 70;
    final h = 20 + rnd.nextDouble() * 60;
    path.quadraticBezierTo(x + w / 2, size.height * yRatio - h, x + w, size.height * yRatio);
    x += w;
  }
  path.lineTo(size.width, size.height);
  path.lineTo(0, size.height);
  path.close();
  c.drawPath(path, Paint()..color = col);
}

void _moon(Canvas c, Size size, Offset pos, double r) {
  final glow = Paint()..color = const Color(0xFFF6E7B2).withValues(alpha: .12)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
  c.drawCircle(pos * size.height / kMapH * 1, r * 3, glow);
  c.drawCircle(pos, r, Paint()..color = const Color(0xFFF2E8C0));
}

void _tree(Canvas c, Offset pos, double s, Color leaf, {Color? trunk}) {
  c.drawRect(Rect.fromCenter(center: pos + Offset(0, s * .28), width: s * .1, height: s * .5), Paint()..color = trunk ?? const Color(0xFF5B4632));
  c.drawCircle(pos, s * .3, Paint()..color = leaf);
  c.drawCircle(pos + Offset(-s * .18, s * .1), s * .22, Paint()..color = leaf);
  c.drawCircle(pos + Offset(s * .18, s * .1), s * .22, Paint()..color = leaf);
}

void _house(Canvas c, Offset pos, double w, double h, {Color wall = const Color(0xFFB89B6E), bool lit = true}) {
  final wallP = Paint()..color = wall;
  c.drawRect(Rect.fromCenter(center: pos + Offset(0, h * .2), width: w, height: h), wallP);
  final roofP = Paint()..color = const Color(0xFF6E4A38);
  final path = Path()
    ..moveTo(pos.dx - w * .62, pos.dy - h * .34)
    ..lineTo(pos.dx, pos.dy - h * .95)
    ..lineTo(pos.dx + w * .62, pos.dy - h * .34)
    ..close();
  c.drawPath(path, roofP);
  // 门
  c.drawRect(Rect.fromCenter(center: Offset(pos.dx, pos.dy + h * .42), width: w * .22, height: h * .42), Paint()..color = const Color(0xFF4A3226));
  // 窗光
  if (lit) {
    c.drawRect(Rect.fromCenter(center: Offset(pos.dx - w * .28, pos.dy), width: w * .18, height: h * .26), Paint()..color = const Color(0xFFF6D67A).withValues(alpha: .9));
    c.drawRect(Rect.fromCenter(center: Offset(pos.dx + w * .28, pos.dy), width: w * .18, height: h * .26), Paint()..color = const Color(0xFFF6D67A).withValues(alpha: .9));
  }
}

void _ground(Canvas c, Size size, Color col) {
  c.drawRect(Rect.fromLTWH(0, size.height * .52, size.width, size.height * .48), Paint()..color = col);
}

void _pathRoad(Canvas c, List<Offset> pts, double w, Color col) {
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final p in pts.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  c.drawPath(path, Paint()..color = col..strokeWidth = w..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
}

double _sx(Size size, double x) => x / kMapW * size.width;
double _sy(Size size, double y) => y / kMapH * size.height;
Offset _pt(Size size, double x, double y) => Offset(_sx(size, x), _sy(size, y));

class SceneBgPainter extends CustomPainter {
  final SceneId scene;
  final double time; // 秒，用于氛围动画
  const SceneBgPainter(this.scene, this.time);

  @override
  void paint(Canvas c, Size size) {
    switch (scene) {
      case SceneId.village: _village(c, size);
      case SceneId.shandao: _shandao(c, size);
      case SceneId.yougu: _yougu(c, size);
      case SceneId.dong: _dong(c, size);
    }
  }

  void _village(Canvas c, Size size) {
    _sky(c, size, [const Color(0xFF2A3A5E), const Color(0xFF6E5A7E), const Color(0xFFD8945A), const Color(0xFFE8B45A)]);
    _moon(c, size, Offset(size.width * .78, size.height * .12), 16);
    _mountains(c, size, yRatio: .30, col: const Color(0xFF3A4460).withValues(alpha: .8));
    _ground(c, size, const Color(0xFF4E6B42));
    // 田埂小路
    _pathRoad(c, [_pt(size, 200, 200), _pt(size, 180, 320), _pt(size, 210, 460), _pt(size, 190, 620)], 26, const Color(0xFF9A8868));
    // 房屋
    _house(c, _pt(size, 80, 250), 66, 44, lit: true);
    _house(c, _pt(size, 330, 240), 72, 48, lit: true);
    _house(c, _pt(size, 60, 470), 60, 40);
    _house(c, _pt(size, 340, 480), 66, 44, lit: true);
    // 树与草
    _tree(c, _pt(size, 150, 180), 40, const Color(0xFF3F5B38));
    _tree(c, _pt(size, 260, 170), 32, const Color(0xFF3F5B38));
    _tree(c, _pt(size, 30, 330), 30, const Color(0xFF385230));
    // 栅栏
    final fence = Paint()..color = const Color(0xFF7A5C42)..strokeWidth = 4..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;
    final fencePath = Path()..moveTo(_sx(size, 230), _sy(size, 520))..lineTo(_sx(size, 370), _sy(size, 520));
    c.drawPath(fencePath, fence);
    // 炊烟（动画）
    final smoke = Paint()..color = Colors.white.withValues(alpha: .10)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    for (var i = 0; i < 3; i++) {
      final t = (time * 10 + i * 2.1) % 6.0;
      c.drawCircle(Offset(_sx(size, 330) + math.sin(t) * 4, _sy(size, 190) - t * 6), 5 + t, smoke);
    }
  }

  void _shandao(Canvas c, Size size) {
    _sky(c, size, [const Color(0xFF1E2C4A), const Color(0xFF31486E)]);
    _moon(c, size, Offset(size.width * .2, size.height * .09), 18);
    _mountains(c, size, yRatio: .26, col: const Color(0xFF25324E));
    _ground(c, size, const Color(0xFF3E5A3C));
    // 蜿蜒山道
    _pathRoad(c, [_pt(size, 180, 640), _pt(size, 150, 520), _pt(size, 230, 400), _pt(size, 170, 280), _pt(size, 250, 160), _pt(size, 300, 80)], 30, const Color(0xFF8A7A5E));
    for (var i = 0; i < 7; i++) {
      _tree(c, _pt(size, 40 + (i * 53) % 320, 200 + (i * 71) % 400), 30 + (i * 7) % 22, const Color(0xFF2F4A30));
    }
    // 草丛点
    final rnd = math.Random(3);
    for (var i = 0; i < 14; i++) {
      c.drawCircle(_pt(size, rnd.nextDouble() * 400, 360 + rnd.nextDouble() * 260), 2, Paint()..color = const Color(0xFF59794E));
    }
  }

  void _yougu(Canvas c, Size size) {
    _sky(c, size, [const Color(0xFF241A2E), const Color(0xFF4A2638), const Color(0xFF6E3030)]);
    _mountains(c, size, yRatio: .28, col: const Color(0xFF2E2030));
    _ground(c, size, const Color(0xFF3E3444));
    _pathRoad(c, [_pt(size, 200, 640), _pt(size, 220, 500), _pt(size, 180, 360), _pt(size, 210, 220), _pt(size, 200, 90)], 26, const Color(0xFF5E4A5E));
    for (var i = 0; i < 8; i++) {
      _tree(c, _pt(size, 30 + (i * 47) % 340, 180 + (i * 63) % 420), 32 + (i * 5) % 20, const Color(0xFF8E3B30));
    }
    // 紫雾（动画）
    final fog = Paint()..color = const Color(0xFF8A4A6E).withValues(alpha: .08)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    for (var i = 0; i < 3; i++) {
      final t = (time * 6 + i * 40) % 120;
      c.drawCircle(Offset(size.width * (0.2 + 0.3 * i), size.height * .8 - t * 2), 34, fog);
    }
    // 萤火
    final rnd = math.Random(11);
    for (var i = 0; i < 6; i++) {
      final tw = (math.sin(time * 3 + i) + 1) / 2;
      c.drawCircle(Offset(_sx(size, rnd.nextDouble() * 400), _sy(size, 300 + rnd.nextDouble() * 320)),
          2, Paint()..color = Color.fromARGB((120 * tw).round(), 220, 170, 90));
    }
  }

  void _dong(Canvas c, Size size) {
    _sky(c, size, [const Color(0xFF0E0A16), const Color(0xFF1A1226), const Color(0xFF241830)]);
    // 洞顶岩柱
    final rock = Paint()..color = const Color(0xFF241C2E);
    final path = Path()..moveTo(0, 0);
    for (var x = 0.0; x <= size.width; x += 40) {
      path.lineTo(x, size.height * .10 + math.sin(x * .08) * 26);
    }
    path.lineTo(size.width, 0);
    path.close();
    c.drawPath(path, rock);
    // 两侧岩壁
    c.drawPath(Path()
      ..moveTo(0, 0)..lineTo(size.width * .12, size.height * .3)
      ..quadraticBezierTo(size.width * .06, size.height * .7, 0, size.height)..close(), rock);
    c.drawPath(Path()
      ..moveTo(size.width, 0)..lineTo(size.width * .88, size.height * .3)
      ..quadraticBezierTo(size.width * .94, size.height * .7, size.width, size.height)..close(), rock);
    _ground(c, size, const Color(0xFF221A2A));
    _pathRoad(c, [_pt(size, 200, 640), _pt(size, 210, 420), _pt(size, 195, 200)], 34, const Color(0xFF3A2C40));
    // 火把（动画）
    for (final px in [60.0, 340.0]) {
      final pos = _pt(size, px, 300);
      c.drawRect(Rect.fromCenter(center: pos + Offset(0, 14), width: 6, height: 34), Paint()..color = const Color(0xFF5B4632));
      final flick = 1 + math.sin(time * 12 + px) * .25;
      c.drawCircle(pos, 9 * flick, Paint()..color = const Color(0xFFFF7A2F)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      c.drawCircle(pos, 4 * flick, Paint()..color = const Color(0xFFFFD54A));
    }
    // 深处妖气（中央上方）
    final evil = Paint()..color = const Color(0xFF8A2F4A).withValues(alpha: .10 + .05 * math.sin(time * 2))..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    c.drawCircle(_pt(size, 200, 150), 60, evil);
  }

  @override
  bool shouldRepaint(covariant SceneBgPainter old) => old.time != time || old.scene != scene;
}
