<p align="center"><img src="icon.png" width="92" alt="方块主义 / Blockism"></p>

<h1 align="center">方块主义 · BLOCKISM</h1>
<p align="center"><strong>存在与连接 · Existence and Connection</strong></p>
<p align="center">
  <a href="#downloads">下载安装 · Download</a>　/　
  <a href="README.zh-CN.md">中文指南</a>　/　
  <a href="README.en.md">English guide</a>　/　
  <a href="https://github.com/fanquanpp/blockism/releases/latest">最新版本 · Latest release</a>
</p>

一座正在褪色的纸城，六位被画错的几何同伴。让黄托起红越过高墙，让橙把绳索绷成桥，再换白走过去。你离开的那个角色会留在原地，成为下一个同伴的路。

Six misdrawn shapes travel through a paper city that’s losing its colour. Bounce Red off Yellow to clear a wall. Stretch Orange’s tether into a bridge, then switch to White to cross it. Each companion stays where you leave them.

![橙为白搭起一座桥 · Orange holds a bridge for White](docs/images/cable.png)

<a id="downloads"></a>
## 下载与升级 · Download & upgrade

**v0.99.13**　·　Windows x64 / Android ARM64　·　简体中文 / English / 日本語

| 平台 · Platform | 下载 · Download | 适用情况 · Which one? |
| --- | --- | --- |
| Windows x64 | [安装版 · Installer (.msi)][msi] | 为当前用户安装 · Install for the current user |
| Windows x64 | [便携版 · Portable (.zip)][zip] | 解压运行 Blockism.exe · Extract and run Blockism.exe |
| Android ARM64 | [标准版 · Android (.apk)][apk] | 首次安装或从 GitHub v0.70.0 升级 · New installs and GitHub v0.70.0 upgrades |
| Android ARM64 | [测试机升级 · Device (.apk)][device] | 仅原 Device 签名用户 · Only for existing Device builds |

**Android 升级**　两份 APK 内容相同，签名不同。遇到冲突时先确认版本，卸载原应用可能清除本地存档。Windows 安装包和程序未做代码签名。[文件校验值][sha]

**Android upgrades**　Both APKs contain the same game but use different signing keys. If Android reports a conflict, check the variant before uninstalling. Uninstalling may erase local saves. Windows builds are unsigned. [SHA-256 checksums][sha]

## 探索纸城 · Explore the paper city

| 井道图 · Shaft atlas | 房间总览 · Room plan |
| --- | --- |
| ![井道图 · Connected districts](docs/images/atlas.png) | ![房间总览 · Live room layout](docs/images/room.png) |

**回到旧路 · Revisit familiar streets**<br>
18 座井串起 108 个分区。遇见新同伴后，回去打开侧门、天窗和近路。<br>
Eighteen shafts link 108 sections. Bring new companions back to open side passages, skylights and shortcuts.

**旅程图鉴 · Field guide**<br>
查看机关动图、沿途手记和已解锁的风景，分别设置标题画面的背景、配色与音乐。<br>
Study animated diagrams, read journal entries and mix unlocked scenery, palettes and music on the title screen.

**离线与联机 · Solo & LAN**<br>
主线离线可玩，支持三份存档和自动保存。也可以挑战每日路线，或在局域网与朋友竞速。<br>
Play the campaign offline with autosave and three save slots. Try a daily route or race a friend over LAN.

## 快速上手 · Quick start

在标题画面右下角切换语言。进入「存档与挑战」管理存档。局内右上角可打开指南、地图、图鉴与暂停菜单。

Change language in the lower-right corner of the title screen. Manage saves under **Saves & Challenges**. The top-right icons open controls, map, field guide and pause.

| 操作 · Action | 键盘 · Keyboard | 手柄默认 · Gamepad |
| --- | --- | --- |
| 移动 · Move | A / D | 左摇杆 · Left stick |
| 跳跃 / 能力 · Jump / Ability | Space / F | A / X |
| 切换同伴 · Switch companion | Q / E | LB / RB |
| 召回全队 · Recall team | R | Y |
| 打开地图 · Open atlas | M | R3 |
| 地图内切换房间总览 · Toggle room plan in atlas | Tab | X |
| 操作指南 · Controls | F1 | L3 |
| 图鉴 / 暂停 · Field guide / Pause | B / Esc | View / Start |

## 开发与许可 · Development & licence

用 **Godot 4.8** 导入 [project.godot](project.godot)，等待资源导入完成后按 F5。开发所需的运行资源已包含在仓库中。

Import [project.godot](project.godot) in **Godot 4.8** and press F5 once the assets finish importing. Runtime assets are included.

[开发与打包 · Build notes](docs/development.md) · [更新记录 · Changelog](CHANGELOG.md) · [问题反馈 · Issues](https://github.com/fanquanpp/blockism/issues) · [MIT](LICENSE) · [字体许可 · Font licence](assets/fonts/LICENSE.txt)

[msi]: https://github.com/fanquanpp/blockism/releases/download/v0.99.13/Blockism-0.99.13-x64.msi
[zip]: https://github.com/fanquanpp/blockism/releases/download/v0.99.13/Blockism-0.99.13-Windows-x64.zip
[apk]: https://github.com/fanquanpp/blockism/releases/download/v0.99.13/Blockism-0.99.13-Android-arm64.apk
[device]: https://github.com/fanquanpp/blockism/releases/download/v0.99.13/Blockism-0.99.13-Android-arm64-Device.apk
[sha]: https://github.com/fanquanpp/blockism/releases/download/v0.99.13/SHA256SUMS.txt
