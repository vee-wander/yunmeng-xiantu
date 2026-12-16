# 云梦仙途 · 回合制修仙 RPG（iOS 单机）

一款类「大话西游」玩法取向的原创单机回合制手游：三族建角、拜师除妖、捕捉召唤兽、装备养成、洞底决战妖王。全部美术为程序化矢量绘制，无内购、无广告、完全离线。本工程为 Flutter 源码，配合 GitHub Actions 云端构建出未签名 IPA，用你自己的 Apple ID 签名后侧载安装到 iPhone，**不上架 App Store**。

---

## 一、上传代码到 GitHub（一次性，约 5 分钟）

1. 注册/登录 [github.com](https://github.com)（已有账号跳过）。
2. 点右上角 **+** → **New repository**：
   - Repository name：`yunmeng-xiantu`
   - 选 **Public**（公共仓库的 macOS 构建机免费；私有仓库要收费，别选）
   - 不要勾选 "Add a README file"
   - 点 **Create repository**
3. 在新仓库页面点 **uploading an existing file** 链接：
   - 把本目录解压后的**全部文件**（`.github`、`ios`、`lib`、`test`、`pubspec.yaml`、`pubspec.lock`、`README.md`、`.gitignore`、`analysis_options.yaml`）拖入上传区。
   - **不要**上传 `.idea`、`.dart_tool`、`build` 这些目录。
   - 若文件多到网页提示超限（一次最多 100 个），分两次：先传根目录文件，再进 `ios`、`lib` 等子目录分别传（保持目录结构不变）。
4. 拉到底部 **Commit changes** 保存。

## 二、云端构建 IPA（自动，约 15~25 分钟）

1. 提交代码后，仓库顶部 **Actions** 标签页会自动开始跑 `Build iOS IPA` 工作流；若没自动跑，点进 **Actions** → 左侧 `Build iOS IPA` → 右侧 **Run workflow** → **Run**。
2. 等黄点变绿勾。**红叉**则点进去看失败日志（通常是网络问题，直接点 Run workflow 重跑一次）。
3. 打开成功的那次运行，页面底部 **Artifacts** 区域 → 点 `yunmeng-xiantu-ipa` 下载（是个 zip）→ 解压得到 **`yunmeng_xiantu.ipa`**（未签名）。

## 三、签名并安装到 iPhone（Windows 操作）

推荐两种工具任选其一：

**方式 A · 爱思助手**（图形化，最省事）
1. 官网 [i4.cn](https://www.i4.cn) 下载 Windows 版，数据线连接 iPhone，手机上点「信任此电脑」。
2. 「工具箱 → IPA 签名（自签）」→ 添加刚下载的 ipa → 选「使用 Apple ID 签名」→ 登录你的 Apple ID。
3. 签名完成 →「安装应用」→ 等手机桌面出现「云梦仙途」图标。

**方式 B · Sideloadly**
1. 官网 sideloadly.io 下载安装。
2. 连接 iPhone → 拖入 ipa → Apple ID 登录（若开启双重认证，需先到 [appleid.apple.com](https://appleid.apple.com) → 登录与安全 → App 专用密码，生成一个专用密码用于此处登录）。
3. 点 **Start** 安装。

**首次打开（重要）**：
设置 → 通用 → VPN 与设备管理 → 找到你的 Apple ID 开发者描述文件 → **信任** → 回桌面打开游戏。

## 四、免费 Apple ID 的限制

- 免费 Apple ID 签名的应用 **7 天过期**，过期后 App 打不开。续期方式：电脑连手机重新用爱思/Sideloadly 签装一次（进度存在手机里，不丢）；或手机上用 AltStore/SideStore 自动刷新（你已在用的那套）。
- 免费 Apple ID 最多同时侧载 3 个应用。
- 想一年免签：Apple Developer Program（99 美元/年）付费账号签名一次管一年。

## 五、改了代码想更新游戏

把 `lib/` 下改动后的文件在 GitHub 网页上覆盖上传（文件页右上角铅笔图标编辑，或重新 upload 同名文件）→ Commit → Actions 自动重出 IPA → 重复第三章安装。

## 六、游戏内容速览

| 系统 | 说明 |
|---|---|
| 种族 | 人族·侠影（均衡/封印+回春）· 仙族·灵虚（雷火法术）· 魔族·罗刹（爆发+吸血） |
| 战斗 | 主角+出战灵兽双人回合制，速度决定出手顺序；攻击冲刺、受击闪白、法术粒子、伤害飘字、捕捉绳索动画 |
| 召唤兽 | 战斗中把妖物打到残血，用「缚妖索」捕捉（最多 4 只，可放生/换出战）；灵兽自动出手，经验为你六成 |
| 养成 | 升级潜能点（体/力/灵/敏）、三槽装备（兵刃/护甲/头饰）、杂货与铁匠商店、客栈休息 |
| 主线 | 拜师 → 山道除妖 ×3 → 幽谷除妖 ×5 → 黑风洞决战黑山老祖；通关后可继续练级、反复讨伐妖王 |

## 七、常见问题

- **构建失败**：进 Actions 看红色步骤的日志。首次失败多半是 GitHub 偶发网络问题，直接重跑。
- **签名报错**：确认 Apple ID 密码正确；开了双重认证的一定要用「App 专用密码」而不是 Apple ID 密码本身。
- **安装后闪退**：99% 是描述文件没信任，或 7 天签名过期，重签即可。
- **想改数值/加内容**：数值全在 `lib/data/game_data.dart`，逻辑在 `lib/battle`、界面在 `lib/screens`，改完重新上传即可。

---
*本项目为个人自用学习产物，全部素材原创程序化生成，不关联网易及《大话西游》任何官方素材。*

> AI生成
