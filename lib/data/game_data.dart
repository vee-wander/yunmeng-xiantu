/// 云梦仙途 · 全部数值与文案数据（种族/法术/妖物/物品/装备/场景）
library;

enum RaceKind { ren, xian, mo }
enum SkillType { phys, mag, seal, heal, mpheal, drain, debuff }
enum TargetKind { one, all, self }
enum ItemKind { hp, mp, cap, exp }
enum EquipSlot { weapon, armor, helm }
enum FoeKind { phys, mag }
enum SceneId { village, shandao, yougu, dong }

class RaceDef {
  final RaceKind kind;
  final String name, desc;
  final int hp, mp, patk, pdef, matk, mdef, spd;
  final double gHp, gMp, gPatk, gPdef, gMatk, gMdef, gSpd;
  final List<String> skills;
  const RaceDef(this.kind, this.name, this.desc, this.hp, this.mp, this.patk,
      this.pdef, this.matk, this.mdef, this.spd, this.gHp, this.gMp, this.gPatk,
      this.gPdef, this.gMatk, this.gMdef, this.gSpd, this.skills);
}

class SkillDef {
  final String id, name, desc;
  final SkillType type;
  final TargetKind target;
  final int mp;
  final double mult;
  const SkillDef(this.id, this.name, this.desc, this.type, this.target, this.mp, this.mult);
}

class MonsterDef {
  final String id, name, desc;
  final int lv, hp, patk, pdef, matk, mdef, spd, exp, gold;
  final double capt;
  final String? skillId;
  final bool boss;
  final FoeKind kind;
  const MonsterDef(this.id, this.name, this.desc, this.lv, this.hp, this.patk,
      this.pdef, this.matk, this.mdef, this.spd, this.exp, this.gold, this.capt,
      this.skillId, this.boss, this.kind);
}

class ItemDef {
  final String id, name, desc;
  final int price;
  final ItemKind kind;
  final int val;
  const ItemDef(this.id, this.name, this.desc, this.price, this.kind, this.val);
}

class EquipDef {
  final String id, name, desc;
  final int price, lv, atk, def, hp;
  final EquipSlot slot;
  final bool magic; // true: 法器(加法攻) false: 兵刃(加物攻)
  const EquipDef(this.id, this.name, this.desc, this.price, this.lv, this.slot,
      this.magic, this.atk, this.def, this.hp);
}

// ---------------- 种族 ----------------
const Map<RaceKind, RaceDef> kRaces = {
  RaceKind.ren: RaceDef(
    RaceKind.ren, '人族 · 侠影', '气血充盈，攻守兼备。裂空斩、封印符、回春术。',
    120, 40, 14, 8, 10, 7, 10,
    14, 5, 2, 1.5, 1.5, 1.2, 1.2, ['zhan', 'fengyin', 'huichun'],
  ),
  RaceKind.xian: RaceDef(
    RaceKind.xian, '仙族 · 灵虚', '灵性超绝，法力滔天。三昧火符、九天雷诀。',
    90, 70, 9, 5, 18, 11, 11,
    9, 8, 1, 1, 3, 1.8, 1.3, ['huofu', 'leijue', 'ningshen'],
  ),
  RaceKind.mo: RaceDef(
    RaceKind.mo, '魔族 · 罗刹', '天生神力，嗜血狂暴。妖煞爪、嗜血咒、魔威慑。',
    105, 35, 18, 6, 11, 6, 12,
    12, 4, 3.2, 1.1, 1.4, 1, 1.4, ['siyao', 'shixue', 'weixia'],
  ),
};

const Map<String, String> kDefaultNames = {
  'ren': '沈青岚', 'xian': '白灵韵', 'mo': '墨离',
};

// ---------------- 法术 ----------------
const Map<String, SkillDef> kSkills = {
  'zhan': SkillDef('zhan', '裂空斩', '全身之力的一击', SkillType.phys, TargetKind.one, 6, 1.6),
  'fengyin': SkillDef('fengyin', '封印符', '封住一名敌人一回合', SkillType.seal, TargetKind.one, 12, 0),
  'huichun': SkillDef('huichun', '回春术', '以灵力治愈自身', SkillType.heal, TargetKind.self, 15, 2.4),
  'huofu': SkillDef('huofu', '三昧火符', '灼烧单体', SkillType.mag, TargetKind.one, 10, 1.7),
  'leijue': SkillDef('leijue', '九天雷诀', '雷霆扫荡全场', SkillType.mag, TargetKind.all, 22, 1.15),
  'ningshen': SkillDef('ningshen', '凝神诀', '静心恢复法力', SkillType.mpheal, TargetKind.self, 0, 0),
  'siyao': SkillDef('siyao', '妖煞爪', '携带妖煞之气的重击', SkillType.phys, TargetKind.one, 8, 1.9),
  'shixue': SkillDef('shixue', '嗜血咒', '伤害的六成化为己血', SkillType.drain, TargetKind.one, 14, 1.4),
  'weixia': SkillDef('weixia', '魔威慑', '重击并削弱敌攻', SkillType.debuff, TargetKind.one, 10, 1.1),
  'huhuo': SkillDef('huhuo', '狐火', '妖异蓝焰灼烧敌人', SkillType.mag, TargetKind.one, 8, 1.5),
  'dushi': SkillDef('dushi', '毒雾', '毒瘴弥漫全场', SkillType.mag, TargetKind.all, 10, 1.2),
  'heifeng': SkillDef('heifeng', '黑风阵', '妖王绝技，席卷全场', SkillType.mag, TargetKind.all, 20, 1.3),
};

// ---------------- 妖物 ----------------
const Map<String, MonsterDef> kMonsters = {
  'linghu': MonsterDef('linghu', '小灵狐', '通体雪白的灵狐幼崽', 1, 55, 8, 3, 13, 6, 12, 12, 6, 1.0, null, false, FoeKind.mag),
  'xiaoyao': MonsterDef('xiaoyao', '小妖', '山间游荡的小妖', 1, 42, 11, 2, 6, 3, 8, 13, 8, .9, null, false, FoeKind.phys),
  'shanxiao': MonsterDef('shanxiao', '山魈', '独脚鬼怪，力大无穷', 3, 75, 18, 5, 8, 5, 10, 26, 16, .75, null, false, FoeKind.phys),
  'huyao': MonsterDef('huyao', '狐妖', '千年狐妖，善使狐火', 4, 68, 12, 4, 21, 9, 13, 32, 20, .7, 'huhuo', false, FoeKind.mag),
  'kulo': MonsterDef('kulo', '骷髅', '幽谷中徘徊的白骨', 5, 88, 22, 7, 12, 6, 11, 40, 22, .65, null, false, FoeKind.phys),
  'shiguo': MonsterDef('shiguo', '石怪', '顽石成精，皮糙肉厚', 6, 130, 24, 16, 8, 8, 6, 52, 28, .6, null, false, FoeKind.phys),
  'zhizhu': MonsterDef('zhizhu', '蜘蛛精', '结网幽谷，口吐毒瘴', 6, 95, 16, 6, 24, 10, 13, 55, 30, .55, 'dushi', false, FoeKind.mag),
  'heixiao': MonsterDef('heixiao', '黑风小妖', '黑山老祖座下小妖', 8, 120, 32, 10, 18, 10, 12, 80, 45, .5, null, false, FoeKind.phys),
  'pangxie': MonsterDef('pangxie', '蟹将', '水府蟹将，甲壳如铁', 9, 160, 38, 18, 14, 12, 9, 95, 52, .45, null, false, FoeKind.phys),
  'heishan': MonsterDef('heishan', '黑山老祖', '盘踞黑风洞的妖王', 12, 1200, 48, 20, 55, 18, 16, 400, 600, 0, 'heifeng', true, FoeKind.mag),
};

// 遇敌组合
const Map<SceneId, List<List<String>>> kMobSets = {
  SceneId.shandao: [
    ['xiaoyao'], ['xiaoyao', 'xiaoyao'], ['shanxiao'], ['huyao'], ['xiaoyao', 'shanxiao'],
  ],
  SceneId.yougu: [
    ['kulo'], ['kulo', 'kulo'], ['shiguo'], ['zhizhu'], ['pangxie'], ['zhizhu', 'kulo'], ['shiguo', 'zhizhu'],
  ],
  SceneId.dong: [
    ['heixiao'], ['heixiao', 'heixiao'], ['heixiao', 'shanxiao'], ['heixiao', 'heixiao', 'shanxiao'],
  ],
};

// ---------------- 物品 ----------------
const Map<String, ItemDef> kItems = {
  'yaox': ItemDef('yaox', '金创药', '恢复 80 气血', 30, ItemKind.hp, 80),
  'yaoz': ItemDef('yaoz', '上等金创药', '恢复 250 气血', 80, ItemKind.hp, 250),
  'lings': ItemDef('lings', '回灵散', '恢复 40 法力', 45, ItemKind.mp, 40),
  'fusuo': ItemDef('fusuo', '缚妖索', '战斗中捕捉残血妖物', 40, ItemKind.cap, 0),
  'jingyan': ItemDef('jingyan', '聚灵丹', '战斗外使用 +100 经验', 150, ItemKind.exp, 100),
};

// ---------------- 装备 ----------------
const Map<String, EquipDef> kEquips = {
  'w1': EquipDef('w1', '桃木剑', '村中木匠所削', 0, 1, EquipSlot.weapon, false, 5, 0, 0),
  'w2': EquipDef('w2', '青钢剑', '百炼青钢打造', 220, 3, EquipSlot.weapon, false, 14, 0, 0),
  'w3': EquipDef('w3', '寒月剑', '寒气森森，斩金断玉', 760, 6, EquipSlot.weapon, false, 28, 0, 0),
  'w4': EquipDef('w4', '镇妖剑', '妖王克星，剑气冲霄', 1800, 10, EquipSlot.weapon, false, 45, 0, 0),
  'r1': EquipDef('r1', '竹节杖', '灵气充盈的竹杖', 180, 1, EquipSlot.weapon, true, 8, 0, 0),
  'r2': EquipDef('r2', '流云法杖', '流云绕顶，法力翻涌', 700, 5, EquipSlot.weapon, true, 20, 0, 0),
  'r3': EquipDef('r3', '紫霄仙杖', '紫霄雷法凝聚其中', 1700, 9, EquipSlot.weapon, true, 36, 0, 0),
  'a1': EquipDef('a1', '粗布衣', '粗布缝制的衣裳', 0, 1, EquipSlot.armor, false, 0, 3, 20),
  'a2': EquipDef('a2', '牛皮甲', '鞣制的牛皮轻甲', 150, 3, EquipSlot.armor, false, 0, 9, 50),
  'a3': EquipDef('a3', '玄铁甲', '玄铁片缀成，刀枪难入', 680, 6, EquipSlot.armor, false, 0, 20, 120),
  'a4': EquipDef('a4', '金丝软甲', '金丝千缕，柔可防身', 1600, 10, EquipSlot.armor, false, 0, 34, 240),
  'h1': EquipDef('h1', '布巾', '寻常布巾', 40, 1, EquipSlot.helm, false, 0, 2, 15),
  'h2': EquipDef('h2', '皮帽', '加厚皮帽', 120, 3, EquipSlot.helm, false, 0, 6, 40),
  'h3': EquipDef('h3', '铁盔', '精铁头盔', 500, 6, EquipSlot.helm, false, 0, 13, 90),
  'h4': EquipDef('h4', '紫金冠', '紫金铸就，仙气缭绕', 1400, 10, EquipSlot.helm, false, 0, 22, 160),
};

// ---------------- 场景 ----------------
const Map<SceneId, ({String name, String tag, String desc})> kScenes = {
  SceneId.village: (name: '清溪村', tag: '安全', desc: '山脚下的宁静村落，炊烟袅袅'),
  SceneId.shandao: (name: '云梦山道', tag: '危险', desc: '蜿蜒的山道，常有妖物出没（妖物 1~4 级）'),
  SceneId.yougu: (name: '落霞幽谷', tag: '凶险', desc: '妖气弥漫的深谷，落叶如血（妖物 5~9 级）'),
  SceneId.dong: (name: '黑风洞', tag: '死地', desc: '黑山老祖的老巢，阴风怒号（妖物 8 级+，洞底即妖王）'),
};

int expNeed(int lv) => 8 * lv * lv + 16 * lv;
const int kMaxLv = 30;
const int kPetMax = 4;
