/// 对话、商店、主菜单（角色/灵兽/行囊/存档）面板
library;

import 'package:flutter/material.dart';
import '../data/game_data.dart';
import '../state/game_state.dart';

const Color kInk = Color(0xFFE8E0CC);
const Color kDim = Color(0xFF9A8F78);
const Color kGold = Color(0xFFD8B25A);
const Color kPanel = Color(0xFF181D2E);
const Color kCard = Color(0xFF26304A);

Future<void> showStoryDialog(BuildContext context, GameState g, String speaker, String text) {
  return showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: kPanel,
      title: Text('💬 $speaker', style: const TextStyle(color: Color(0xFFF5EDDC), fontSize: 17)),
      content: Text(text, style: const TextStyle(color: kInk, fontSize: 14, height: 1.7)),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB33A2B)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('继续'),
        ),
      ],
    ),
  );
}

Future<void> openDrugShop(BuildContext context, GameState g) async {
  await _shopSheet(context, g, '🛒 杂货铺 · 王婆', ['yaox', 'yaoz', 'lings', 'fusuo', 'jingyan']);
}

Future<void> openForgeShop(BuildContext context, GameState g) async {
  final ids = kEquips.entries.where((e) => e.value.price > 0).map((e) => e.key).toList();
  await _shopSheet(context, g, '🔨 铁匠铺 · 老周', ids, isEquip: true);
}

Future<void> _shopSheet(BuildContext context, GameState g, String title, List<String> ids, {bool isEquip = false}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: kPanel,
    isScrollControlled: true,
    builder: (_) => _ShopSheet(g: g, title: title, ids: ids, isEquip: isEquip),
  );
}

class _ShopSheet extends StatefulWidget {
  final GameState g;
  final String title;
  final List<String> ids;
  final bool isEquip;
  const _ShopSheet({required this.g, required this.title, required this.ids, required this.isEquip});
  @override
  State<_ShopSheet> createState() => _ShopSheetState();
}

class _ShopSheetState extends State<_ShopSheet> {
  GameState get g => widget.g;

  void _refresh() => setState(() {});

  void _buyItem(String id) {
    final it = kItems[id]!;
    if (g.gold < it.price) {
      _toast(context, '王婆：客官，钱不够呀。');
      return;
    }
    g.gold -= it.price;
    g.addItem(id);
    g.save();
    _refresh();
  }

  void _buyEquip(String id) {
    final e = kEquips[id]!;
    if (g.p!.lv < e.lv) {
      _toast(context, '老周：后生，功力不够使不动它！');
      return;
    }
    if (g.gold < e.price) {
      _toast(context, '老周：钱不够，老朽不赊账。');
      return;
    }
    g.gold -= e.price;
    final old = g.equip[e.slot];
    g.equip[e.slot] = id;
    if (old != null && kEquips[old] != null && kEquips[old]!.price > 0) {
      final back = (kEquips[old]!.price / 2).round();
      g.gold += back;
      _toast(context, '旧物折价 $back 两，已算在里头。');
    }
    final s = g.stats();
    if (g.p!.hp > s.hp) g.p!.hp = s.hp;
    g.save();
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Row(children: [
              Text(widget.title, style: const TextStyle(color: Color(0xFFF5EDDC), fontSize: 17)),
              const Spacer(),
              Text('💰 ${g.gold}', style: const TextStyle(color: kGold, fontSize: 15)),
            ]),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: widget.ids.length,
              itemBuilder: (_, i) {
                final id = widget.ids[i];
                if (widget.isEquip) {
                  final e = kEquips[id]!;
                  final stat = e.magic ? '法攻+${e.atk}' : '物攻+${e.atk}';
                  final extra = e.def > 0 ? ' 防御+${e.def}' : '';
                  final hp = e.hp > 0 ? ' 气血+${e.hp}' : '';
                  final cur = g.equip[e.slot] == id;
                  final can = g.p!.lv >= e.lv && g.gold >= e.price;
                  return ListTile(
                    dense: true,
                    title: Text('${cur ? '✅ ' : ''}${e.name}',
                        style: TextStyle(color: cur ? kGold : kInk, fontSize: 15)),
                    subtitle: Text('$stat$extra$hp · 需${e.lv}级 · ${e.desc}',
                        style: const TextStyle(color: kDim, fontSize: 11)),
                    trailing: TextButton(
                      onPressed: can ? () => _buyEquip(id) : null,
                      child: Text('${e.price}两', style: TextStyle(color: can ? kInk : const Color(0xFF6A6155))),
                    ),
                  );
                } else {
                  final it = kItems[id]!;
                  final can = g.gold >= it.price;
                  return ListTile(
                    dense: true,
                    title: Text(it.name, style: const TextStyle(color: kInk, fontSize: 15)),
                    subtitle: Text('${it.desc} · 持有${g.itemCount(id)}', style: const TextStyle(color: kDim, fontSize: 11)),
                    trailing: TextButton(
                      onPressed: can ? () => _buyItem(id) : null,
                      child: Text('${it.price}两', style: TextStyle(color: can ? kInk : const Color(0xFF6A6155))),
                    ),
                  );
                }
              },
            ),
          ),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('离开')),
        ],
      ),
    );
  }
}

void _toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg, style: const TextStyle(color: kInk)),
    backgroundColor: const Color(0xFF26304A),
    duration: const Duration(milliseconds: 1400),
  ));
}

// ---------------- 主菜单 ----------------

void openMenu(BuildContext context, GameState g, {AnimationController? worldTicker}) {
  worldTicker?.stop();
  showModalBottomSheet(
    context: context,
    backgroundColor: kPanel,
    isScrollControlled: true,
    builder: (_) => _MenuSheet(g: g),
  ).whenComplete(() => worldTicker?.forward());
}

class _MenuSheet extends StatefulWidget {
  final GameState g;
  const _MenuSheet({required this.g});
  @override
  State<_MenuSheet> createState() => _MenuSheetState();
}

class _MenuSheetState extends State<_MenuSheet> {
  int _tab = 0;
  GameState get g => widget.g;

  @override
  Widget build(BuildContext context) {
    final s = g.stats();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(children: [
                const Text('☰ 菜单', style: TextStyle(color: Color(0xFFF5EDDC), fontSize: 17)),
                const Spacer(),
                Text('💰 ${g.gold} 两', style: const TextStyle(color: kGold, fontSize: 14)),
                const SizedBox(width: 10),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, color: kDim)),
              ]),
            ),
            Row(
              children: [
                for (final (i, t) in ['角色', '灵兽', '行囊', '存档'].indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          backgroundColor: _tab == i ? kCard : const Color(0xFF141824),
                          foregroundColor: _tab == i ? kGold : kDim,
                        ),
                        onPressed: () => setState(() => _tab = i),
                        child: Text(t, style: const TextStyle(fontSize: 14)),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: switch (_tab) {
                0 => _charTab(s),
                1 => _petTab(),
                2 => _bagTab(),
                _ => _saveTab(),
              },
            ),
          ],
        ),
      ),
    );
  }

  // 角色
  Widget _charTab(Stats s) {
    final pl = g.p!;
    final race = kRaces[pl.race]!;
    Widget kv(String k, String v, [VoidCallback? add]) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          child: Row(children: [
            Text(k, style: const TextStyle(color: kDim, fontSize: 13)),
            const Spacer(),
            Text(v, style: const TextStyle(color: kInk, fontSize: 13)),
            if (add != null) ...[
              const SizedBox(width: 6),
              SizedBox(
                height: 28,
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(backgroundColor: kCard, foregroundColor: kGold),
                  onPressed: add,
                  child: const Text('+', style: TextStyle(fontSize: 14)),
                ),
              ),
            ],
          ]),
        );
    return ListView(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Text('${race.name} · ${pl.name} · Lv.${pl.lv}',
            style: const TextStyle(color: Color(0xFFF5EDDC), fontSize: 16)),
      ),
      kv('气血', '${pl.hp}/${s.hp}', pl.potFree > 0 ? () { g.addPot('ti'); setState(() {}); } : null),
      kv('法力', '${pl.mp}/${s.mp}', pl.potFree > 0 ? () { g.addPot('ling'); setState(() {}); } : null),
      kv('物攻', '${s.patk}', pl.potFree > 0 ? () { g.addPot('li'); setState(() {}); } : null),
      kv('物防', '${s.pdef}'),
      kv('法攻', '${s.matk}'),
      kv('法防', '${s.mdef}'),
      kv('速度', '${s.spd}', pl.potFree > 0 ? () { g.addPot('min'); setState(() {}); } : null),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Text('可用潜能：${pl.potFree}（体=气血15 · 力=物攻2 · 灵=法攻2/法力6 · 敏=速度2）',
            style: const TextStyle(color: kGold, fontSize: 11)),
      ),
      const Divider(color: Color(0xFF39415C)),
      for (final slot in EquipSlot.values)
        kv(slot == EquipSlot.weapon ? '兵刃' : slot == EquipSlot.armor ? '护甲' : '头饰',
            g.equip[slot] != null && kEquips[g.equip[slot]!] != null ? kEquips[g.equip[slot]!]!.name : '— 未装备 —'),
      const Divider(color: Color(0xFF39415C)),
      for (final skId in race.skills)
        kv(kSkills[skId]!.name, '${kSkills[skId]!.mp}法力 · ${kSkills[skId]!.desc}'),
    ]);
  }

  // 灵兽
  Widget _petTab() {
    if (g.pets.isEmpty) {
      return const Center(child: Text('尚无召唤兽。\n战斗中把妖物打到残血，用「缚妖索」即可捕捉。',
          textAlign: TextAlign.center, style: TextStyle(color: kDim, height: 1.8)));
    }
    return ListView.builder(
      itemCount: g.pets.length,
      itemBuilder: (_, i) {
        final p = g.pets[i];
        final ps = GameState.petStats(p);
        final active = g.activePet == i;
        final m = kMonsters[p.mid]!;
        return ListTile(
          leading: SizedBox(width: 44, height: 44, child: CustomPaint(painter: _MiniMonster(m.id))),
          title: Text('${p.name} Lv.${p.lv}${active ? '（出战）' : ''}',
              style: TextStyle(color: active ? kGold : kInk, fontSize: 15)),
          subtitle: Text('血${p.hp}/${ps.hp} · 物攻${ps.patk} · 法攻${ps.matk} · 速${ps.spd}\n技能：${p.mid != 'linghu' && m.skillId != null ? kSkills[m.skillId]!.name : '无'}',
              style: const TextStyle(color: kDim, fontSize: 11)),
          isThreeLine: true,
          trailing: Wrap(spacing: 6, children: [
            TextButton(
              onPressed: () { setState(() => g.activePet = active ? -1 : i); g.save(); },
              child: Text(active ? '休息' : '出战', style: const TextStyle(color: kGold)),
            ),
            TextButton(
              onPressed: () => _confirmRelease(i),
              child: const Text('放生', style: TextStyle(color: Color(0xFFD0604F))),
            ),
          ]),
        );
      },
    );
  }

  void _confirmRelease(int i) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kPanel,
        title: const Text('放生确认', style: TextStyle(color: Color(0xFFF5EDDC), fontSize: 16)),
        content: Text('确定放生「${g.pets[i].name}」吗？', style: const TextStyle(color: kInk)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('再想想')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB33A2B)),
            onPressed: () {
              if (g.activePet == i) g.activePet = -1;
              setState(() => g.pets.removeAt(i));
              g.save();
              Navigator.of(ctx).pop();
            },
            child: const Text('放生'),
          ),
        ],
      ),
    );
  }

  // 行囊
  Widget _bagTab() {
    final list = g.items.entries.where((e) => (kItems[e.key]?.price ?? 0) >= 0 && e.value > 0).toList();
    if (list.isEmpty) return const Center(child: Text('空空如也', style: TextStyle(color: kDim)));
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (_, i) {
        final en = list[i];
        final it = kItems[en.key]!;
        return ListTile(
          title: Text('${it.name} ×${en.value}', style: const TextStyle(color: kInk, fontSize: 15)),
          subtitle: Text(it.desc, style: const TextStyle(color: kDim, fontSize: 11)),
          trailing: it.kind == ItemKind.cap
              ? const Text('战斗中使用', style: TextStyle(color: kDim, fontSize: 12))
              : TextButton(
                  onPressed: () => _useFieldItem(en.key),
                  child: const Text('使用', style: TextStyle(color: kGold)),
                ),
        );
      },
    );
  }

  void _useFieldItem(String id) {
    final it = kItems[id]!;
    final s = g.stats();
    if (it.kind == ItemKind.hp) {
      g.takeItem(id);
      g.p!.hp = math_min(s.hp, g.p!.hp + it.val);
      final pet = g.activePetObj();
      if (pet != null && pet.hp < GameState.petStats(pet).hp * .5) {
        pet.hp = math_min(GameState.petStats(pet).hp, pet.hp + it.val);
      }
      g.save();
      setState(() {});
    } else if (it.kind == ItemKind.mp) {
      g.takeItem(id);
      g.p!.mp = math_min(s.mp, g.p!.mp + it.val);
      g.save();
      setState(() {});
    } else if (it.kind == ItemKind.exp) {
      g.takeItem(id);
      final ups = g.gainPlayerExp(it.val);
      g.save();
      _toast(context, ups > 0 ? '药力化开，连升 $ups 级！潜能 +${ups * 3}' : '药力化开，经验 +${it.val}');
      setState(() {});
    }
  }

  // 存档
  Widget _saveTab() {
    return ListView(children: [
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text('每场战斗与关键操作后自动保存到本机，关机也不会丢失。',
            style: TextStyle(color: kInk, fontSize: 14, height: 1.7)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: FilledButton.tonal(
          style: FilledButton.styleFrom(backgroundColor: kCard, foregroundColor: kInk),
          onPressed: () { g.save(); _toast(context, '已保存。'); },
          child: const Text('立即保存'),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: TextButton(
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFD0604F)),
          onPressed: () => _confirmWipe(),
          child: const Text('删除存档 · 重新开始'),
        ),
      ),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text('玩法提示\n· 妖物气血将尽时，用缚妖索捕捉。\n· 出战灵兽随你战斗并自动出手，经验为你六成。\n· 升级获得的潜能点在「角色」页分配。',
            style: TextStyle(color: kDim, fontSize: 12, height: 1.8)),
      ),
    ]);
  }

  void _confirmWipe() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kPanel,
        title: const Text('⚠️ 删除存档', style: TextStyle(color: Color(0xFFD0604F), fontSize: 16)),
        content: const Text('将清空全部进度，无法恢复。确定？', style: TextStyle(color: kInk)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('再想想')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB33A2B)),
            onPressed: () async {
              await g.wipe();
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (mounted) Navigator.of(context).pop(true);
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }
}

int math_min(int a, int b) => a < b ? a : b;

class _MiniMonster extends CustomPainter {
  final String mid;
  const _MiniMonster(this.mid);
  @override
  void paint(Canvas c, Size size) {
    // actors.drawMonster 依赖场景模块，这里轻量绘制
    c.drawCircle(size.center(Offset.zero), size.width * .3, Paint()..color = const Color(0xFF26304A));
    final icon = switch (mid) {
      'linghu' || 'huyao' => '🦊',
      'xiaoyao' || 'heixiao' => '👺',
      'shanxiao' => '👹',
      'kulo' => '💀',
      'shiguo' => '🗿',
      'zhizhu' => '🕷️',
      'pangxie' => '🦀',
      'heishan' => '😈',
      _ => '❔',
    };
    final tp = TextPainter(
      text: TextSpan(text: icon, style: TextStyle(fontSize: size.width * .55)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, size.center(Offset.zero) - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _MiniMonster old) => old.mid != mid;
}
