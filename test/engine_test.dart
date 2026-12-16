import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:yunmeng_xiantu/data/game_data.dart';
import 'package:yunmeng_xiantu/state/game_state.dart';
import 'package:yunmeng_xiantu/battle/battle_engine.dart';

void main() {
  test('新角色属性正确（含初始装备）', () {
    final g = GameState();
    g.newGame(RaceKind.mo, '测试');
    final s = g.stats();
    // 魔族 105 + 粗布衣20 = 125
    expect(s.hp, 125);
    expect(g.p!.lv, 1);
    expect(g.p!.potFree, 0);
  });

  test('经验升级与潜能点', () {
    final g = GameState();
    g.newGame(RaceKind.ren, '测试');
    final ups = g.gainPlayerExp(expNeed(1) + 5);
    expect(ups, 1);
    expect(g.p!.lv, 2);
    expect(g.p!.potFree, 3);
    expect(g.p!.exp, 5);
  });

  test('战斗：一轮玩家指令可推进且能胜利', () {
    final g = GameState();
    g.newGame(RaceKind.mo, '测试');
    // 先拜师拿灵狐，避免无宠差异
    g.q.metMaster = true;
    g.pets.add(Pet(mid: 'linghu', name: '小灵狐', lv: 1, exp: 0, hp: 55));
    g.activePet = 0;
    final engine = BattleEngine(g, ['xiaoyao'], SceneId.shandao, random: Random(7));
    var guard = 0;
    while (!engine.ended && guard++ < 200) {
      engine.step();
      if (engine.waitingPlayer) {
        engine.playerAttack(0);
      }
    }
    expect(engine.ended, true);
    expect(g.p!.hp, greaterThan(0));
    // 小妖被击败后获得经验与金钱
    expect(g.gold, greaterThan(80));
    expect(g.p!.exp + (g.p!.lv - 1) * expNeed(1), greaterThan(0));
  });

  test('捕捉：残血妖物可被收服', () {
    final g = GameState();
    g.newGame(RaceKind.ren, '测试');
    g.addItem('fusuo');
    final engine = BattleEngine(g, ['shanxiao'], SceneId.shandao, random: Random(3));
    var guard = 0;
    var captured = false;
    while (!engine.ended && guard++ < 200) {
      engine.step();
      if (engine.waitingPlayer) {
        if (!captured) {
          engine.foes[0].hp = 2; // 打到残血
          engine.playerCapture(0);
          captured = true;
        } else {
          engine.playerAttack(0);
        }
      }
    }
    expect(captured, true);
    expect(g.pets.length, 1);
    expect(g.itemCount('fusuo'), 0);
  });

  test('升级潜能加点影响属性', () {
    final g = GameState();
    g.newGame(RaceKind.xian, '测试');
    g.p!.potFree = 3;
    final before = g.stats().matk;
    g.addPot('ling');
    expect(g.stats().matk, before + 2);
    expect(g.p!.potFree, 2);
  });
}
