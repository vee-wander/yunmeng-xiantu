/// 程序化矢量绘制：主角/灵兽/妖物/Boss（全部代码绘制，无外部素材）
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/game_data.dart';

void _fill(Canvas c, Path p, Color col) {
  final paint = Paint()..style = PaintingStyle.fill..color = col..isAntiAlias = true;
  c.drawPath(p, paint);
}

Path _circlePath(Offset c, double r) => Path()..addOval(Rect.fromCircle(center: c, radius: r));

/// 主角（种族配色：人=青衫 / 仙=月白 / 魔=玄红），phase: 行走相位 0~1
void drawHero(Canvas c, RaceKind race, Offset center, double size, {double phase = 0}) {
  final s = size;
  final bob = math.sin(phase * 2 * math.pi) * s * .02;
  final o = center + Offset(0, bob);
  final Color robe;
  final Color trim;
  switch (race) {
    case RaceKind.ren: robe = const Color(0xFF4A6B5E); trim = const Color(0xFFD8C9A3);
    case RaceKind.xian: robe = const Color(0xFFB9C7D8); trim = const Color(0xFF6F86B8);
    case RaceKind.mo: robe = const Color(0xFF6E2B26); trim = const Color(0xFFE0A45C);
  }
  // 袍身（梯形）
  final robeP = Path()
    ..moveTo(o.dx, o.dy - s * .18)
    ..lineTo(o.dx - s * .16, o.dy + s * .34)
    ..quadraticBezierTo(o.dx, o.dy + s * .42, o.dx + s * .16, o.dy + s * .34)
    ..close();
  _fill(c, robeP, robe);
  // 腿部行走
  final legSwing = math.sin(phase * 2 * math.pi) * s * .05;
  final legP = Path()
    ..moveTo(o.dx - s * .07, o.dy + s * .30)
    ..lineTo(o.dx - s * .07 + legSwing, o.dy + s * .44)
    ..lineTo(o.dx + s * .02 + legSwing, o.dy + s * .44)
    ..lineTo(o.dx + s * .02, o.dy + s * .30)
    ..close();
  _fill(c, legP, const Color(0xFF2B2B33));
  final legP2 = Path()
    ..moveTo(o.dx + s * .03, o.dy + s * .30)
    ..lineTo(o.dx + s * .03 - legSwing, o.dy + s * .44)
    ..lineTo(o.dx + s * .12 - legSwing, o.dy + s * .44)
    ..lineTo(o.dx + s * .12, o.dy + s * .30)
    ..close();
  _fill(c, legP2, const Color(0xFF34343E));
  // 腰带
  _fill(c, Path()
    ..moveTo(o.dx - s * .10, o.dy + s * .12)
    ..lineTo(o.dx + s * .10, o.dy + s * .12)
    ..lineTo(o.dx + s * .10, o.dy + s * .17)
    ..lineTo(o.dx - s * .10, o.dy + s * .17)
    ..close(), trim);
  // 手臂
  _fill(c, _circlePath(Offset(o.dx - s * .13, o.dy + s * .02), s * .045), robe);
  _fill(c, _circlePath(Offset(o.dx + s * .13, o.dy + s * .02), s * .045), robe);
  // 头
  _fill(c, _circlePath(Offset(o.dx, o.dy - s * .26), s * .085), const Color(0xFFE8C9A0));
  // 斗笠
  final hatP = Path()
    ..moveTo(o.dx - s * .22, o.dy - s * .28)
    ..quadraticBezierTo(o.dx, o.dy - s * .52, o.dx + s * .22, o.dy - s * .28)
    ..quadraticBezierTo(o.dx, o.dy - s * .34, o.dx - s * .22, o.dy - s * .28)
    ..close();
  _fill(c, hatP, const Color(0xFF5B4632));
  // 剑/杖（背后斜插）
  final wp = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * .02
    ..strokeCap = StrokeCap.round
    ..color = race == RaceKind.xian ? const Color(0xFF9B7BD8) : const Color(0xFFC9CFD8);
  c.drawLine(Offset(o.dx + s * .14, o.dy - s * .42), Offset(o.dx + s * .26, o.dy + s * .10), wp);
  _fill(c, _circlePath(Offset(o.dx + s * .14, o.dy - s * .44), s * .03), const Color(0xFFD8B25A));
}

/// 统一入口：按怪物 id 绘制
void drawMonster(Canvas c, String mid, Offset center, double size, {double phase = 0}) {
  switch (mid) {
    case 'linghu': _fox(c, center, size, const Color(0xFFF2EFE9), const Color(0xFF8A8378), phase, cute: true);
    case 'huyao': _fox(c, center, size, const Color(0xFFD8763E), const Color(0xFF5B2E18), phase, cute: false);
    case 'xiaoyao': _imp(c, center, size, const Color(0xFF7BA05B), dark: false);
    case 'heixiao': _imp(c, center, size, const Color(0xFF4B3B6E), dark: true);
    case 'shanxiao': _brute(c, center, size);
    case 'kulo': _skeleton(c, center, size, phase);
    case 'shiguo': _golem(c, center, size);
    case 'zhizhu': _spider(c, center, size, phase);
    case 'pangxie': _crab(c, center, size);
    case 'heishan': _boss(c, center, size, phase);
    default: _imp(c, center, size, const Color(0xFF7BA05B), dark: false);
  }
}

void _fox(Canvas c, Offset o, double s, Color fur, Color dark, double phase, {required bool cute}) {
  final tailWag = math.sin(phase * 2 * math.pi) * s * .06;
  // 尾
  final tailP = Path()
    ..moveTo(o.dx + s * .18, o.dy + s * .18)
    ..quadraticBezierTo(o.dx + s * .34, o.dy + s * .10, o.dx + s * .30 + tailWag, o.dy - s * .12)
    ..quadraticBezierTo(o.dx + s * .24, o.dy + s * .04, o.dx + s * .14, o.dy + s * .10)
    ..close();
  _fill(c, tailP, fur);
  _fill(c, _circlePath(Offset(o.dx + s * .29 + tailWag, o.dy - s * .10), s * .045), dark);
  // 身
  _fill(c, _circlePath(Offset(o.dx - s * .02, o.dy + s * .14), s * .17), fur);
  // 头
  _fill(c, _circlePath(Offset(o.dx, o.dy - s * .12), s * .15), fur);
  // 耳
  _fill(c, Path()..moveTo(o.dx - s * .13, o.dy - s * .20)..lineTo(o.dx - s * .20, o.dy - s * .38)..lineTo(o.dx - s * .03, o.dy - s * .23)..close(), fur);
  _fill(c, Path()..moveTo(o.dx + s * .13, o.dy - s * .20)..lineTo(o.dx + s * .20, o.dy - s * .38)..lineTo(o.dx + s * .03, o.dy - s * .23)..close(), fur);
  // 鼻/眼
  _fill(c, _circlePath(Offset(o.dx + s * .13, o.dy - s * .10), s * .022), const Color(0xFF2B2B33));
  if (cute) {
    _fill(c, _circlePath(Offset(o.dx - s * .05, o.dy - s * .14), s * .018), const Color(0xFF2B2B33));
    _fill(c, _circlePath(Offset(o.dx + s * .06, o.dy - s * .14), s * .018), const Color(0xFF2B2B33));
  } else {
    // 狐妖妖瞳
    _fill(c, _circlePath(Offset(o.dx - s * .05, o.dy - s * .14), s * .03), const Color(0xFFD8492F));
    _fill(c, _circlePath(Offset(o.dx + s * .07, o.dy - s * .14), s * .03), const Color(0xFFD8492F));
  }
}

void _imp(Canvas c, Offset o, double s, Color skin, {required bool dark}) {
  // 身
  _fill(c, _circlePath(Offset(o.dx, o.dy + s * .12), s * .20), skin.withValues(alpha: dark ? .95 : 1));
  // 头
  _fill(c, _circlePath(Offset(o.dx, o.dy - s * .18), s * .16), skin);
  // 角
  _fill(c, Path()..moveTo(o.dx - s * .10, o.dy - s * .28)..lineTo(o.dx - s * .16, o.dy - s * .46)..lineTo(o.dx - s * .04, o.dy - s * .31)..close(), const Color(0xFFE8C9A0));
  _fill(c, Path()..moveTo(o.dx + s * .10, o.dy - s * .28)..lineTo(o.dx + s * .16, o.dy - s * .46)..lineTo(o.dx + s * .04, o.dy - s * .31)..close(), const Color(0xFFE8C9A0));
  // 眼
  _fill(c, _circlePath(Offset(o.dx - s * .06, o.dy - s * .19), s * .026), const Color(0xFFFFD54A));
  _fill(c, _circlePath(Offset(o.dx + s * .06, o.dy - s * .19), s * .026), const Color(0xFFFFD54A));
  // 獠牙
  _fill(c, Path()..moveTo(o.dx - s * .04, o.dy - s * .07)..lineTo(o.dx - s * .02, o.dy + s * .01)..lineTo(o.dx - s * .00, o.dy - s * .07)..close(), Colors.white);
  _fill(c, Path()..moveTo(o.dx + s * .04, o.dy - s * .07)..lineTo(o.dx + s * .02, o.dy + s * .01)..lineTo(o.dx, o.dy - s * .07)..close(), Colors.white);
  // 肚兜
  _fill(c, _circlePath(Offset(o.dx, o.dy + s * .10), s * .08), const Color(0xFFC0392B));
}

void _brute(Canvas c, Offset o, double s) {
  // 山魈：宽壮红棕
  _fill(c, Path()
    ..moveTo(o.dx - s * .26, o.dy + s * .30)
    ..quadraticBezierTo(o.dx - s * .30, o.dy - s * .10, o.dx, o.dy - s * .26)
    ..quadraticBezierTo(o.dx + s * .30, o.dy - s * .10, o.dx + s * .26, o.dy + s * .30)
    ..close(), const Color(0xFF8A4B2F));
  // 面盘
  _fill(c, _circlePath(Offset(o.dx, o.dy - s * .10), s * .15), const Color(0xFFD8674A));
  // 眉骨眼
  _fill(c, _circlePath(Offset(o.dx - s * .06, o.dy - s * .12), s * .024), const Color(0xFFF6E7B2));
  _fill(c, _circlePath(Offset(o.dx + s * .06, o.dy - s * .12), s * .024), const Color(0xFFF6E7B2));
  // 鼻孔
  _fill(c, _circlePath(Offset(o.dx - s * .03, o.dy - s * .05), s * .014), const Color(0xFF2B1A12));
  _fill(c, _circlePath(Offset(o.dx + s * .03, o.dy - s * .05), s * .014), const Color(0xFF2B1A12));
  // 獠牙
  _fill(c, Path()..moveTo(o.dx - s * .09, o.dy - s * .00)..lineTo(o.dx - s * .06, o.dy + s * .08)..lineTo(o.dx - s * .03, o.dy - s * .00)..close(), Colors.white);
  _fill(c, Path()..moveTo(o.dx + s * .09, o.dy - s * .00)..lineTo(o.dx + s * .06, o.dy + s * .08)..lineTo(o.dx + s * .03, o.dy - s * .00)..close(), Colors.white);
}

void _skeleton(Canvas c, Offset o, double s, double phase) {
  final sway = math.sin(phase * 2 * math.pi) * s * .02;
  // 腿骨
  final boneP = Paint()..style = PaintingStyle.stroke..strokeWidth = s * .028..strokeCap = StrokeCap.round..color = const Color(0xFFE7E3D3);
  c.drawLine(Offset(o.dx - s * .07, o.dy + s * .10) + Offset(sway, 0), Offset(o.dx - s * .08, o.dy + s * .34), boneP);
  c.drawLine(Offset(o.dx + s * .07, o.dy + s * .10) + Offset(-sway, 0), Offset(o.dx + s * .08, o.dy + s * .34), boneP);
  // 脊柱+肋
  c.drawLine(Offset(o.dx, o.dy - s * .02), Offset(o.dx, o.dy + s * .12), boneP);
  for (var i = 0; i < 3; i++) {
    final y = o.dy + s * .00 + i * s * .05;
    c.drawCircle(Offset(o.dx - s * .08, y), s * .02, Paint()..color = const Color(0xFFE7E3D3));
    c.drawCircle(Offset(o.dx + s * .08, y), s * .02, Paint()..color = const Color(0xFFE7E3D3));
  }
  // 骨盆
  _fill(c, _circlePath(Offset(o.dx, o.dy + s * .12), s * .05), const Color(0xFFE7E3D3));
  // 手臂
  c.drawLine(Offset(o.dx - s * .06, o.dy), Offset(o.dx - s * .20, o.dy + s * .06 + sway), boneP);
  c.drawLine(Offset(o.dx + s * .06, o.dy), Offset(o.dx + s * .20, o.dy + s * .06 - sway), boneP);
  // 头骨
  _fill(c, _circlePath(Offset(o.dx, o.dy - s * .16), s * .13), const Color(0xFFF2EEE0));
  // 下颌
  _fill(c, _circlePath(Offset(o.dx, o.dy - s * .07), s * .08), const Color(0xFFE7E3D3));
  // 眼窝
  _fill(c, _circlePath(Offset(o.dx - s * .05, o.dy - s * .17), s * .032), const Color(0xFF1A1F2E));
  _fill(c, _circlePath(Offset(o.dx + s * .05, o.dy - s * .17), s * .032), const Color(0xFF1A1F2E));
  // 幽火瞳
  _fill(c, _circlePath(Offset(o.dx - s * .05, o.dy - s * .17), s * .014), const Color(0xFF7AC07A));
  _fill(c, _circlePath(Offset(o.dx + s * .05, o.dy - s * .17), s * .014), const Color(0xFF7AC07A));
}

void _golem(Canvas c, Offset o, double s) {
  final stone = Paint()..color = const Color(0xFF7D838C)..isAntiAlias = true;
  // 身块
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(o.dx, o.dy + s * .08), width: s * .5, height: s * .44), Radius.circular(s * .08)), stone);
  // 头块
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(o.dx, o.dy - s * .20), width: s * .30, height: s * .26), Radius.circular(s * .06)), Paint()..color = const Color(0xFF8B929B));
  // 岩纹
  final crack = Paint()..style = PaintingStyle.stroke..strokeWidth = s * .015..color = const Color(0xFF5C626B);
  c.drawLine(Offset(o.dx - s * .12, o.dy - s * .02), Offset(o.dx - s * .04, o.dy + s * .10), crack);
  c.drawLine(Offset(o.dx + s * .16, o.dy + s * .00), Offset(o.dx + s * .08, o.dy + s * .14), crack);
  // 苔藓
  _fill(c, _circlePath(Offset(o.dx - s * .15, o.dy - s * .14), s * .05), const Color(0xFF6B8F5A));
  _fill(c, _circlePath(Offset(o.dx + s * .13, o.dy - s * .28), s * .04), const Color(0xFF6B8F5A));
  // 目（符文红光）
  _fill(c, _circlePath(Offset(o.dx - s * .06, o.dy - s * .20), s * .024), const Color(0xFFD8492F));
  _fill(c, _circlePath(Offset(o.dx + s * .06, o.dy - s * .20), s * .024), const Color(0xFFD8492F));
}

void _spider(Canvas c, Offset o, double s, double phase) {
  final legP = Paint()..style = PaintingStyle.stroke..strokeWidth = s * .026..strokeCap = StrokeCap.round..color = const Color(0xFF2E2333);
  for (var i = 0; i < 4; i++) {
    final sway = math.sin(phase * 2 * math.pi + i) * s * .02;
    final spread = .18 + i * .10;
    c.drawLine(Offset(o.dx - s * .14, o.dy + s * .02), Offset(o.dx - s * spread - s * .06, o.dy - s * .12 + sway), legP);
    c.drawLine(Offset(o.dx - s * .14, o.dy + s * .04), Offset(o.dx - s * spread - s * .02, o.dy + s * .18 - sway), legP);
    c.drawLine(Offset(o.dx + s * .14, o.dy + s * .02), Offset(o.dx + s * spread + s * .06, o.dy - s * .12 - sway), legP);
    c.drawLine(Offset(o.dx + s * .14, o.dy + s * .04), Offset(o.dx + s * spread + s * .02, o.dy + s * .18 + sway), legP);
  }
  // 腹
  _fill(c, _circlePath(Offset(o.dx, o.dy + s * .12), s * .17), const Color(0xFF3A2C40));
  // 红纹
  _fill(c, Path()..moveTo(o.dx - s * .04, o.dy + s * .04)..lineTo(o.dx + s * .04, o.dy + s * .04)..lineTo(o.dx, o.dy + s * .14)..close(), const Color(0xFFC0392B));
  // 头胸
  _fill(c, _circlePath(Offset(o.dx, o.dy - s * .08), s * .11), const Color(0xFF443349));
  // 复眼
  _fill(c, _circlePath(Offset(o.dx - s * .05, o.dy - s * .11), s * .026), const Color(0xFFD8492F));
  _fill(c, _circlePath(Offset(o.dx + s * .05, o.dy - s * .11), s * .026), const Color(0xFFD8492F));
}

void _crab(Canvas c, Offset o, double s) {
  // 腿
  final legP = Paint()..style = PaintingStyle.stroke..strokeWidth = s * .03..strokeCap = StrokeCap.round..color = const Color(0xFFA03A28);
  for (final dx in [-1.0, 1.0]) {
    for (var i = 0; i < 3; i++) {
      c.drawLine(Offset(o.dx + dx * s * .16, o.dy + s * .08), Offset(o.dx + dx * (s * .26 + i * s * .06), o.dy + s * .26), legP);
    }
  }
  // 钳
  for (final dx in [-1.0, 1.0]) {
    _fill(c, _circlePath(Offset(o.dx + dx * s * .30, o.dy - s * .06), s * .085), const Color(0xFFC0492F));
    _fill(c, Path()
      ..moveTo(o.dx + dx * s * .38, o.dy - s * .14)
      ..lineTo(o.dx + dx * s * .46, o.dy - s * .02)
      ..lineTo(o.dx + dx * s * .32, o.dy - s * .02)
      ..close(), const Color(0xFFC0492F));
  }
  // 壳
  _fill(c, Path()
    ..moveTo(o.dx - s * .24, o.dy + s * .06)
    ..quadraticBezierTo(o.dx, o.dy - s * .22, o.dx + s * .24, o.dy + s * .06)
    ..quadraticBezierTo(o.dx, o.dy + s * .22, o.dx - s * .24, o.dy + s * .06)
    ..close(), const Color(0xFFB8442C));
  // 壳高光+眼
  _fill(c, _circlePath(Offset(o.dx - s * .10, o.dy - s * .04), s * .03), Colors.white.withValues(alpha: .25));
  _fill(c, _circlePath(Offset(o.dx - s * .06, o.dy - s * .14), s * .026), const Color(0xFF1A1F2E));
  _fill(c, _circlePath(Offset(o.dx + s * .06, o.dy - s * .14), s * .026), const Color(0xFF1A1F2E));
}

void _boss(Canvas c, Offset o, double s, double phase) {
  final aura = math.sin(phase * 2 * math.pi) * s * .02;
  // 妖气底座
  _fill(c, _circlePath(Offset(o.dx, o.dy + s * .34), s * .30), const Color(0xFF14101E).withValues(alpha: .8));
  // 巨袍身躯
  _fill(c, Path()
    ..moveTo(o.dx - s * .34, o.dy + s * .36)
    ..quadraticBezierTo(o.dx - s * .40, o.dy - s * .20, o.dx, o.dy - s * .34)
    ..quadraticBezierTo(o.dx + s * .40, o.dy - s * .20, o.dx + s * .34, o.dy + s * .36)
    ..close(), const Color(0xFF1F1830));
  // 肩部尖刺
  for (final dx in [-1.0, 1.0]) {
    _fill(c, Path()
      ..moveTo(o.dx + dx * s * .20, o.dy - s * .16)
      ..lineTo(o.dx + dx * s * .34, o.dy - s * .38)
      ..lineTo(o.dx + dx * s * .30, o.dy - s * .06)
      ..close(), const Color(0xFF3A2C52));
  }
  // 头
  _fill(c, _circlePath(Offset(o.dx, o.dy - s * .22 + aura), s * .13), const Color(0xFF2B2140));
  // 双角
  _fill(c, Path()..moveTo(o.dx - s * .08, o.dy - s * .30)..lineTo(o.dx - s * .22, o.dy - s * .56)..lineTo(o.dx - s * .02, o.dy - s * .34)..close(), const Color(0xFF6E5A8C));
  _fill(c, Path()..moveTo(o.dx + s * .08, o.dy - s * .30)..lineTo(o.dx + s * .22, o.dy - s * .56)..lineTo(o.dx + s * .02, o.dy - s * .34)..close(), const Color(0xFF6E5A8C));
  // 燃烧红目
  final eye = Paint()..color = const Color(0xFFFF3B2F)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
  c.drawCircle(Offset(o.dx - s * .05, o.dy - s * .24 + aura), s * .028, eye);
  c.drawCircle(Offset(o.dx + s * .05, o.dy - s * .24 + aura), s * .028, eye);
  // 爪（黑风）
  final claw = Paint()..style = PaintingStyle.stroke..strokeWidth = s * .03..color = const Color(0xFF4A3A6C)..strokeCap = StrokeCap.round;
  c.drawLine(Offset(o.dx + s * .34, o.dy), Offset(o.dx + s * .52, o.dy - s * .10), claw);
  c.drawLine(Offset(o.dx + s * .34, o.dy), Offset(o.dx + s * .54, o.dy + s * .02), claw);
}

/// NPC：村长/云鹤真人/王婆/老周/店小二（简版人形）
void drawNpc(Canvas c, String kind, Offset o, double s) {
  const colors = <String, Color>{
    'chief': Color(0xFF7A8899), 'master': Color(0xFFD9DCE8),
    'aunt': Color(0xFFB56A9E), 'smith': Color(0xFF8A6A4A), 'waiter': Color(0xFF5F8FB0),
  };
  final robe = colors[kind] ?? const Color(0xFF7A8899);
  // 袍
  _fill(c, Path()
    ..moveTo(o.dx, o.dy - s * .16)
    ..lineTo(o.dx - s * .14, o.dy + s * .32)
    ..quadraticBezierTo(o.dx, o.dy + s * .40, o.dx + s * .14, o.dy + s * .32)
    ..close(), robe);
  // 头
  final face = kind == 'master' ? const Color(0xFFEFE4D0) : const Color(0xFFE8C9A0);
  _fill(c, _circlePath(Offset(o.dx, o.dy - s * .24), s * .08), face);
  // 白须（村长/真人）
  if (kind == 'chief' || kind == 'master') {
    _fill(c, Path()
      ..moveTo(o.dx - s * .05, o.dy - s * .22)
      ..lineTo(o.dx + s * .05, o.dy - s * .22)
      ..lineTo(o.dx, o.dy - s * .04)
      ..close(), Colors.white);
  }
  // 发髻（妇人）
  if (kind == 'aunt') {
    _fill(c, _circlePath(Offset(o.dx, o.dy - s * .34), s * .035), const Color(0xFF3A2B33));
  }
  // 道冠（真人）
  if (kind == 'master') {
    _fill(c, Path()..moveTo(o.dx - s * .05, o.dy - s * .32)..lineTo(o.dx, o.dy - s * .42)..lineTo(o.dx + s * .05, o.dy - s * .32)..close(), const Color(0xFF2F4A6E));
    // 拂尘
    final staff = Paint()..style = PaintingStyle.stroke..strokeWidth = s * .02..strokeCap = StrokeCap.round..color = const Color(0xFF8A6A4A);
    c.drawLine(Offset(o.dx + s * .16, o.dy - s * .30), Offset(o.dx + s * .20, o.dy + s * .24), staff);
    _fill(c, _circlePath(Offset(o.dx + s * .16, o.dy - s * .34), s * .045), Colors.white.withValues(alpha: .9));
  }
  // 挎篮（王婆）
  if (kind == 'aunt') {
    _fill(c, _circlePath(Offset(o.dx + s * .17, o.dy + s * .04), s * .06), const Color(0xFFC9A35A));
    _fill(c, _circlePath(Offset(o.dx + s * .17, o.dy + s * .04), s * .03), const Color(0xFFE07A5A));
  }
  // 锤子（老周）
  if (kind == 'smith') {
    final handle = Paint()..style = PaintingStyle.stroke..strokeWidth = s * .022..strokeCap = StrokeCap.round..color = const Color(0xFF5B4632);
    c.drawLine(Offset(o.dx + s * .17, o.dy), Offset(o.dx + s * .26, o.dy - s * .20), handle);
    c.drawRect(Rect.fromCenter(center: Offset(o.dx + s * .28, o.dy - s * .24), width: s * .09, height: s * .09), Paint()..color = const Color(0xFF8B929B));
    // 围裙
    _fill(c, Path()..moveTo(o.dx - s * .08, o.dy + s * .06)..lineTo(o.dx + s * .08, o.dy + s * .06)..lineTo(o.dx + s * .06, o.dy + s * .26)..lineTo(o.dx - s * .06, o.dy + s * .26)..close(), const Color(0xFF5A4A3A));
  }
  // 毛巾（店小二）
  if (kind == 'waiter') {
    _fill(c, Path()..moveTo(o.dx - s * .07, o.dy - s * .30)..lineTo(o.dx + s * .07, o.dy - s * .30)..lineTo(o.dx + s * .05, o.dy - s * .24)..lineTo(o.dx - s * .05, o.dy - s * .24)..close(), Colors.white);
  }
  // 手杖（村长）
  if (kind == 'chief') {
    final staff = Paint()..style = PaintingStyle.stroke..strokeWidth = s * .02..strokeCap = StrokeCap.round..color = const Color(0xFF6E5A44);
    c.drawLine(Offset(o.dx + s * .16, o.dy - s * .24), Offset(o.dx + s * .18, o.dy + s * .30), staff);
  }
}
