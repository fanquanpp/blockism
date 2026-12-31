# 纸城的编辑、打包与复验

## v0.99.28 发布检查

- 先读[美术规范](设计与美术规范.md)和[验收记录](0.99.28发布验收.md)。使用 Godot 4.8 导入后执行 `python tools/blockism.py pack-check` 和 `python tools/font_coverage_check.py`。
- 城景每层仅保留最近两组网格。街区建筑（索引 1）按幕、关卡和井道状态缓存，其余层按幕与地点类型缓存。局内从岛上的街道观察，完整岛体只用于总览。增加可变绘制参数时同步更新缓存键。用 `godot --windowed --resolution 960x540 --fixed-fps 60 --script tests/skyline_cache_check.gd` 比较重复绘制成本。
- 纸纹原图保留 1254 × 1254。导入时等比限制到 1024，WebP 质量 0.90。改动后复查暗部纤维、折面与全屏立绘。
- 公开包使用原项目、正常解锁和 Android 版本号 93。独立测试包仅在隔离副本加入验收脚本，禁止上传。对 MSI、ZIP、APK 生成 SHA256SUMS.txt，上传后逐项核验大小与摘要。

转场的画面测量、存档与竞速兼容性、移动端复验方法见[转场与体验自检](转场与体验自检.md)。

## 0.99.18 构建与按需加载

测试、编辑和导出使用 Godot 4.8 stable，提交 6b1d9928d，标准模板 4.8.stable。用同一可执行文件运行以下命令。发布前检查生成文件差异并与地图一起提交。

```sh
godot --version
godot --headless --import
godot --headless --script res://tools/index_rooms.gd
python tools/rule_id.py
python tools/check_architecture.py
```

City.tscn 继续用于编辑。运行时从 room_index.json 建立轻量目录，当前街区与前后街区持有真实机关。跨区时先准备新场景，完成转场再回收离开窗口的机关。竞速沿赛段列表选择窗口。地图与手记共用一份不进入场景树的预览。远距离跳转仍会同步加载，测试转场要同时记录入口耗时和渲染帧时间。

新增直接访问 Main.I 或 settings.cfg 会触发 tests/dependency_limits.json 的逐文件检查。降低依赖后同步收紧对应上限。

## 会话与分区维护

- `data/streets.json` 的下标兼容已有存档。新增分区只追加，保留场景节点名。用 `Main.street(id)` 读取分区。旧存档没有 street 字段时沿用原索引，标识冲突时跳过旧落点。
- `SessionController` 统一重置房间和清理上一轮输入。轮盘、井口请求与撤销快照不得跨房间沿用。主控交接走 `RosterController.assign_leader`。运行 `tests/session_check.gd` 检查 1,000 次切换和六个角色实例的复用。
- 音乐图鉴独立试听，退出释放音源。运行 `tests/library_check.gd` 检查快捷入口和曲目切换。修改井口后同时运行 `wells_check`、`checkpoint_check` 和 `gamepad_check`。
- Android 默认画质采用 720 高度的逻辑视口，精细画质保留原生界面分辨率，3D 短边最多 1080 像素。测量时记录设备、画质、房间号和帧时间分位数。静态天际线按周期合批，移动层保留视差。

## 运行时边界与回归

| 模块 | 状态归属与维护方式 |
| --- | --- |
| 角色与输入 | 角色生命周期依次经过活动、死亡、复活淡入，离队时回池。淡入时可以移动。SeatInput 按设备分配第二席。GameTime 负责轮盘减速与还原，联机不减速。 |
| 固定物理步 | Main 先调用 PhysicsPipeline.prepare 处理换人、能力计时和机关接触，再判定通行，最后按阵容顺序执行 simulate。换房后丢弃旧步。客机仅插值。 |
| 起步 | movement_tuning.gd 中的 launch_ratio 默认 0.30，按摇杆输入后的目标速度计算。只影响静止地面起步。冰面、起跳帧、空中和已有动量继续走加速曲线。 |
| 机关和回响 | DeviceCatalog 对应检查器的 33 种机关。CitySection 按类型、落点和回路建索引。RunEffects.Id 的 19 个编号与原有种子选项一一对应。 |
| 记录 | RoomSnapshot 仅用于同一房间内撤销。角色和机关以角色编号和局部节点名引用。SaveSchema 校验持久进度、迁移旧落点。SaveJob 在后台写入独立副本，写入 schema 7。读取旧档时迁移字段。主档和备份中选有效提交序号较大的一份，临时文件不参与恢复。 |
| 剧情 | data/story_rooms.json 的机关使用具名字段。event 选择剧情行为，entry 对应街区内容 ID，dialogue 指定 chapter_one.json 中的文本组。 |
| 页面 | PageRouter 管理页面进出、来源、焦点、暂停和控件清理。新增页面同时检查返回路径和非法入口。 |
| 联机 | LanProtocol 独立定义合作与竞速协议。双方都需使用本次更新后的程序。合作按序号和房间代次接收整帧，竞速保留独立计分和断线续跑。 |

开发时在 Godot 启动参数末尾传入 `-- --frame-stats`，每 300 帧打印帧间隔、逻辑耗时、最近一次后台写入耗时、节点、绘制调用与静态内存。时间以微秒计。固定帧率回归仅用于验证规则，测量真实耗时需取消固定帧率。

```sh
godot --headless --script res://tests/architecture_check.gd
godot --headless --fixed-fps 60 --script res://tests/session_check.gd
godot --headless --fixed-fps 10 --script res://tests/traverse.gd
```

## 场景和规则

| 工作 | 入口 | 维护方式 |
| --- | --- | --- |
| 入口、存档与镜头 | `scenes/Main.tscn` · `scripts/core` | 场景只装载一份玩家队列和一座城市。保留应用名“几何构成”，以继续读取旧用户目录。 |
| 地形 | `scenes/world/City.tscn` · `scenes/world/strips` · `scenes/world/suites` | 双击分区场景，移动节点，调整宽高、回路、同伴、顺序和位移。改长度后，在 City 上按「按行程顺序拼接」，保存并做整程测试。 |
| 交互 | `scripts/world` · `scripts/entities/player` | 梁从左上角量宽高，感应区从地面向上量。带有相同 circuit 的触点联动。order 大于零的踏板和顶触点需同时满足。 |
| 角色 | `data/characters` · `assets/models` · `art_source` | 经典红、黄、蓝的资源独立保存。新增模型在 Blender 原稿编辑。运行时读取烘焙网格。 |
| 画面 | `scripts/journey` · `scripts/art` · `shaders/pressed_fibre.gdshader` | 远景和机关分开绘制。Varnish 的 fibre_weight 控制纸纹强度。省电或高对比关闭纸纹。 |
| 声音 | `data/music` · `assets/audio` · `scripts/fx` | 九首场景配乐 Ogg 循环，城市底噪独立淡入。SFX 池里的纸声按横向位置声像定位。 |
| 菜单与触控 | `scripts/ui` | Overlay 分配输入和焦点，Preferences 管分类设置，TouchDeck 管多指。图鉴由 FieldGuide 和 Folio 绘制。 |
| 跑酷和竞速 | `scripts/journey/expedition.gd` · `race_link.gd` | 临时重排同一批实体场景，结束后还原。切勿向主线存档写入临时序号。 |
| 验收 | `tests` · `tools` | 录屏、测试和打包脚本均排除在运行包外。历史策划稿、备份、检查缓存与本机导出物单独留在本地。 |

在 Godot 编辑器里可以直接调整平台和触发器。编辑器的碰撞预览用于摆放，运行场景查看纸面表现。默认故事文案来自 `scripts/journey/chapters.json`，手记来自 `story.gd`。增减主线片段时应同时更新存档范围、流程用例、图鉴和候选池。

## 续玩、背景和语言

- 主线进入分区时更新 story.next。scripts/core/journey_checkpoint.gd 在 resume 节记录固定平台节点名、横向偏移、角色、回访方向与锁定回路。改名或移动地块后请跑 tests/checkpoint_check.gd。没有可用落点时保留分区入口。井道使用 wells.at。挑战和联机不覆盖主线落点。
- scripts/ui/scenery_book.gd 复用 city_ink.gd 的天空和视差，七幕样本由 RECORDS 选择。添加幕时同步调整 PrintArt.ACT、颜色与图鉴样本。cover_collection.gd 根据本旅程到访记录和通关状态筛选场景，尾声需通关。cover 分组分别保存 backdrop、palette 和 music，-1 表示默认。
- data/ui/locales.json 以中文原句为键，值依次为英语和日语。优先录入完整句，动态计数和按键组合可录入片段。修改后用 python tools/subset_font.py --jp 及日文原字体路径更新日文字库，再做字体覆盖检查。窗口模式运行 tests/locale_check.gd 可对照三语截图。

## 在 Godot 里调整字幕、动效和图标

打开 [ArtDesk.tscn](../scenes/ui/ArtDesk.tscn)，按 F6。在运行窗口按左右键切换机关。回到编辑器选中根节点，调整 Tip Index、Width、Text Scale、Dye 和 Story。这里的试排参数只影响预览。建议先看窄屏和 130% 字号，再进实际分区看触屏布局。预览台已从 Windows 和 Android 的发行预设中排除。

| 想改的内容 | 编辑入口 | 如何验证 |
| --- | --- | --- |
| 分区首访字幕 | 打开分区场景，选根节点，填写 Narration。留空时按场景 ID 回退到章节文本。Hint 设置关卡提示。 | 使用新存档验证首访，打开图鉴核对手记。第 32 号场景等到接住三次光才播放。 |
| 机关教学 | [presentation.tres](../data/ui/presentation.tres) 的 Reading 分组下修改 Tips 对应键的值。键与 CityPiece.kind 一致。 | 从未学过该机关的存档靠近它，点击卡片核对图鉴。井口交互优先。 |
| 字幕样式 | [PaperStrip.tscn](../scenes/ui/PaperStrip.tscn) 的颜色、内边距和字号。Main 场景中 Interface/Overlay 下分别实例化 Subtitle 和 Hint。字体资源为 data/ui 下的 headline.tres 和 body.tres。 | Sample 和 Sample Icon 供预览。游戏运行时会更新正文、图标和强调色。手动换行也会保留。 |
| 转场与回弹 | presentation.tres 的 Transitions 分组以秒为单位。[rebound.tres](../data/ui/rebound.tres) 为起跳、落地、换人和复活共用的 Curve。 | 横轴为动作进度，纵轴为形变比例，建议保持起点 1 和终点 0。负值产生轻微反弹。碰撞体不跟随形变。 |
| 更换图标 | 在 [icons.tres](../data/ui/icons.tres) 的 Icons 字典，把纹理拖到对应键的值上。保持键名，尤其是六位同伴的 `_print` 后缀。 | 在预览台检查明暗和透明边缘，在游戏里复核菜单、地块和图鉴。 |

**素材交接**　游戏图标使用透明 PNG。data/ui/icons.tres 引用 48 张图标和 6 张角色印样。保留对应 .import 的 UID 和多级纹理设置。发行包使用 Godot 导入的纹理，源格式统一不代表 GPU 绘制成本降低。角色立绘直接使用六个 ArrayMesh 原模。启动图标的五张 1024 像素母版位于 art_source/brand_layers/，运行 godot --headless --script tools/bake_icon.gd 重建桌面图标与 Android 图层。配乐和环境声使用 Ogg Vorbis，短音效和音符保留 WAV。

**显示顺序**　动作反馈优先于首访旁白，旁白被打断后重新获得一次完整阅读时间。重复触发相同反馈不会延长计时，切换分区丢弃旧内容。玩家可以在辅助功能里分别调整字号、字幕停留时间和减弱动态。停留时间影响之后出现的字幕及机关教学。

在项目根目录运行以下检查。把 godot 换成本机的 Godot 4.8 可执行文件名。带窗口的检查还会记录预览台、大字号触屏和井道转场画面。

```powershell
godot --windowed --resolution 1280x720 --fixed-fps 60 --script res://tests/presentation_check.gd
python -X utf8 tools/font_coverage_check.py
```

### 0.95 主线编排

主线的 108 个分区共 6668 格。前 34 个场景节点沿用旧存档编号，追加分区使用独立编号。运行时和编辑器按 chapters.json 的 rank 排序。after 指定相遇进度和章节配色。旧存档从原地点继续，新加入的早期路段可以用另一个存档从头体验。

直接在 Godot 修改分区时保存对应 tscn。修改长度后重新拼接。tools 下的 score_first、score_middle、score_last、score_grove、score_glass、score_star 与 score_folds 是本版初始编排原稿，重新执行会覆盖对应的分区场景和 tests 下的路线清单。保留手工改动时只编辑场景与清单，再用 python tools/assemble.py 同步行程、文案与输入路线。保持分组内的存档编号稳定，重排或删除条目需要迁移旧存档。

## 机关绘制与引导

在 CityPiece 中设置 kind、width、circuit 和 pigment。风轨、静水与踏板的节点原点放在可行走表面左端，图形向下嵌入，编辑器预览使用同一基线。折跃门 fold 的 travel 为入口中心到出口落点的世界坐标偏移。出口应落在稳定平台上。指定 circuit 后先接通回路。指定 pigment 后只有对应同伴会被传送。首次提示由 scripts/ui/encounter.gd 维护，按存档记录，点击可跳转至对应的 FieldGuide 动画。关闭引导不会关闭机关图形。

## 保存与重试

相机由 `scripts/core/follow_camera.gd` 管理。水平死区随可视宽度变化，短跳保留上次落脚高度，井道长落时按下降速度向下预看。横向边界按行程首尾计算，井内改用本井范围。跨入口或召回时调用 `reset()` 清空惯性。用 `tests/camera_check.gd` 检查不同帧率、转向和井道边界。

`scripts/art/folded_stock.gd` 绘制单向台、闸门折面和动态背景。静态地块在 CitySection 初始化时标记同高接缝，接触面保持在碰撞顶边。调整入口外观时同步检查 `passage_ink.gd` 和旅程图鉴最后四页。

井道由 `scripts/world/wells.gd` 按需构建，位于 City 以外，保留原 108 个分区的存档 ID。每六个相邻行程共用一座井。`LINKS` 的三列为起始井、目标井和同伴 ID，`WINDOWS` 依次为原场景 ID、gallery 编号、落地场景 ID 和同行角色。井号、行程和楼层在代码里从零开始。每个存档的 `wells` 记录探访、井内落点和同行状态，`passages` 记录近路、侧门和天窗。初次载入线性旧档时，按原进度恢复此前必遇的同伴。

主线双向切换时记录当前分区，暂停菜单按行程顺序从本存档的 `seen` 找到最远位置。回程从出口侧入场，续玩与召回仍从当前分区入口开始。拾取刻印时即时记录；0.99.4 起通过后台串行写入合并连续变更，在暂停、换档或退出前等待保存完成。安全梁记录只在本段有效，召回全队会清空临时落点。三份本地存档使用 `user://city.cfg`、`city.cfg.1` 和 `city.cfg.2`，原存档默认在第一份。临时文件验证成功后再替换，保留可用备份。无法识别的新版文件保持只读。键位、声音、显示和触控偏好随切换带过去。

共鸣每组各抽一次短跑和一次长途联动。每两段选一枚回响，共三次，也可以保持原有手感。连续向前落地从第三次开始每次减 0.3 秒，失足加两秒。每日记录按 UTC 区分。独自挑战时按 10 Hz 记录位置，最多保留 30 分钟的身影。分别保留今日路线以及最近一次非每日路线的最佳身影。编码版本和路线码必须匹配。中途离开会结束本局。

联网仅在主动建房或加入时启动。ENet 的四位码用于区分房间，适用于可信局域网。位置样本每秒最多 20 次。分段成绩用单独的可靠消息传输，双方完成后按房主单数段、客人双数段汇总。联机中每名玩家控制自己的角色与机关，不共享存档和物理权威。没有公网大厅、账号、服务器排行榜和反作弊裁判。版本不兼容时须提高协议号。

## 素材

- `art_source/Blockism.blend` 和 `Companions.blend` 是模型原稿。使用 Blender 执行 `art_source/export.py` 后，先核对待烘焙名称，再用 Godot 执行 `tools/bake_models.gd`。只有明确要更新经典原稿时才重新烘焙前三位。角色图章由 `tools/print_cast.gd` 输出。
- 用 `tools/bake_stock.gd` 重建纸纤维纹理。批量更新中文前，运行 `python tools/subset_font.py <NotoSansSC-VF.ttf原文件>` 和 `python tools/font_coverage_check.py`。保留 OFL 许可。
- 已包含游戏所需的音乐和音效。重做环境声需 NumPy、SciPy 和 FFmpeg。本机母带在 `art_source/sound_masters/score99`，不进入版本库和发行包。`python tools/paper_foley.py` 从 foley.wav 生成交互、纸声、音符和环境层。`python tools/audio_pack.py` 从同名 WAV 生成九首循环和配套资源，可在命令后指定单首名字。没有 WAV 母带时保留库中的 Ogg。导入后确认循环选项。
- Android 使用 ARM64 发布模板。导出未签名 APK 后，可用 `python tools/prepare_android.py input.apk icons.apk` 补齐主题图标引用并显式指定桌面入口图标。随后使用 Android SDK 的 zipalign 按 16 KiB 对齐、apksigner 签名和验证。测试机沿用旧包名与测试证书，正式发布需单独安排应用标识、签名和迁移。不要把密钥放进项目。

## 检查命令

以 Godot 4.8 标准版可执行文件替换 godot。先建立本地 `.shots/pov` 目录。录像时单独运行窗口，避免切换焦点触发自动暂停。

```text
godot --headless --import
godot --headless --fixed-fps 60 --script tests/city_check.gd
godot --headless --fixed-fps 60 --script tests/geometry_check.gd
godot --headless --fixed-fps 60 --script tests/company_check.gd
godot --headless --fixed-fps 60 --script tests/transition_check.gd
godot --headless --fixed-fps 60 --script tests/interaction_check.gd
godot --headless --fixed-fps 60 --script tests/traverse.gd
godot --headless --fixed-fps 60 --script tests/backtrack_check.gd
godot --headless --fixed-fps 60 --script tests/gallery_check.gd
godot --headless --fixed-fps 60 --script tests/wells_check.gd
godot --headless --fixed-fps 60 --script tests/relay_check.gd
godot --resolution 1280x720 --fixed-fps 60 --script tests/opening_check.gd
godot --resolution 1280x720 --fixed-fps 60 --script tests/menu_check.gd
godot --resolution 1280x720 --fixed-fps 60 --script tests/guide_check.gd
godot --resolution 1280x720 --fixed-fps 60 --script tests/route_screen_check.gd
godot --resolution 1280x720 --fixed-fps 30 --write-movie .shots/pov/run.avi --script tests/journey_review.gd -- run
```

双进程回环验收须先启动房主，再启动客人。两个进程都只连接本机。

```text
godot --headless --script tests/lan_check.gd -- host 47483
godot --headless --script tests/lan_check.gd -- guest 47483
```

## Android 覆盖升级

桌面调试默认只将 Windows Desktop 标为可运行。Android 预设仍可导出。需要编辑器一键部署时，在导出窗口将 Android 设为可运行，这会重新开启编辑器的设备轮询。若 ADB 启动失败，先从相同用户环境执行 SDK 中的 platform-tools/adb.exe devices，再检查编辑器 SDK 路径和进程启动权限。嵌入式调试窗口使用编辑器的尺寸和窗口模式。

- 包名保持 com.example.speedrouge，启动别名保持 com.godot.game.GodotAppLauncher。发布前使用 apksigner verify --print-certs 比对旧 APK 与候选包。相同包名仍需要匹配的签名。GitHub v0.70.0 的证书 SHA-256 以 48a805716e9d 开头，本地 0.99.8 测试包以 5cf1f6c87d5c 开头。两种测试包不可交叉覆盖。
- 在独立导出目录关闭 package/signed，执行 prepare_android.py 后再对齐和签名。用 aapt dump xmltree 检查 AndroidManifest.xml 的 application 与 activity-alias，两个 icon 应指向同一 mipmap。若模板格式变化，应先检查新模板。用 tools/check_launcher.py 检查成品图层。
- 用 adb install -r 覆盖，核对 firstInstallTime、versionName、原有存档及实际桌面图标。若应用信息图标正确但小米桌面仍显示旧图，可重启手机刷新。请保留桌面布局和游戏数据。

## v0.99.18 发布与复验

- [双语首页](../README.md) · [中文指南](../README.zh-CN.md) · [English guide](../README.en.md) · [发行包](https://github.com/fanquanpp/blockism/releases/latest)
- 仅发布 Device 签名的 Blockism-0.99.18-Android-arm64.apk。验证签名、版本和 16 KiB 对齐后再覆盖测试。将 APK、MSI 和便携 ZIP 的 SHA-256 写入 SHA256SUMS.txt。
- Windows 便携版包含嵌入资源的 Blockism.exe 和 LICENSE。用 WiX 4 编译 tools/windows.wxs 生成当前用户安装包。编译参数 Version、Bin、Icon 分别对应发行版本、程序目录和图标文件。用 Windows Installer 管理解包，核对解包程序与便携版程序的 SHA-256。
- tests/gamepad_check.gd 使用模拟手柄事件检查按键互换、保存、断开、菜单和地图。tests/layout_check.gd 覆盖菜单缩放与触控命中。实体手柄手感、Windows 完整安装卸载、从 v0.70.0 实际存档升级仍需实机验证。

## 0.99.9 的检查范围

- `geometry_check.gd` 逐一检查已编排的场景、机关尺寸、支撑面、传送落点、刻印与悬铃净空、角色碰撞轮廓以及系线桥。红、蓝采用正方体，黄采用长方体。紫、白、橙分别采用三棱柱、正八面体和正四面体凸包。白与橙的正视投影同为菱形，三维截面各不相同。
- overview_check.gd 在图形模式下检查三种语言、三种比例、各主题入口、返回路径与命中范围。截图写入 build/overview/。
- `company_check.gd` 检查当前分区阵容；`opening_check.gd` 检查开场跳过和输入隔离；`transition_check.gd` 检查进入各段及密集保存后的最新进度。
- 以上是现有测试的用途，不是本次文档更新重新执行后的通过报告。跨设备联机、Android 真机触控、实体手柄和首次游玩体验仍应实测。

## 0.95 的验证边界

- 108 段连续渲染回放从标题到结局共 213351 个物理帧，约 59 分 16 秒。单独分段交互测试通过 play_desk 手动发出键盘、摇杆和模拟触控指令，包含失足、绕路、折跃、图鉴、回头补开机关，结局计 45 枚刻印。分段控制可停下来观察画面，不能用来估算玩家实时初见时长。
- 联机测试用本机两个 ENet 进程，检查双向赠送、重复赠送抑制和断线续跑。未做跨设备网络和触屏真机测试。

## 0.94 的验证边界

- 68 段连续物理回放共 115290 个物理帧，约 32 分钟。固定步长的输入路线包含刻意对位和等待，未收集所有刻印。不能由此推断初见时长。
- 双进程回环覆盖长距离位置、可靠分段成绩、结算、重连房间和断线续跑。未做异地网络、双真机和实体手柄测试。
- tests/journey_review.gd 支持在输出名称后附加 resume=61 等参数，从指定分区的测试存档开始录制。回放窗口忽略焦点切换，游戏本身仍自动暂停。

## 0.93 的验证边界

- 原稿中红、黄、蓝的三个网格和三份角色定义逐个比对一致。
- 从空存档实际渲染主线，按键和模拟触摸连续从屋顶走到结尾。录像 18,360 帧，30 FPS，时长 10 分 12 秒。复用熟练路线，不代表初见时长和正常实时渲染性能。
- 内容检查覆盖 34 段、66 张图鉴、三份存档、抽取去重、局内三选一、结束还原、手柄及触控事件。实际操作复核包括故意失足、紫在灯后恢复实体、触控换人、蓝翻转与三次接光。
- 图形复核使用 Windows D3D12。标准横屏、宽屏、4∶3 与低画质分别取样。联机已做本机双进程测试。发行前仍需 Android 真机触控、不同 GPU 帧时间、实体手柄、跨机网络与新玩家盲测。

## 设计资料

计时与重试参考 [Celeste 更新记录](https://www.celestegame.com/changelog.html)。固定日程与局内选择参考 [Dead Cells 每日挑战](https://deadcells.com/daily/ranking) 和 [版本记录](https://deadcells.com/patchnotes/3)。焦点和输入评审采用 [Xbox 导航指南](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112) 与 [输入指南](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107/)。移动端着色器设计查阅了 [Godot GPU 优化](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html) 和 [屏幕纹理回读文档](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html)。局域网传输参考 [Godot 多人网络文档](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html)。

### 旅程、连摆与双机复验

- 在 Godot 4.8 下运行 `--headless --fixed-fps 60 --script tests/traverse.gd`，包含原街区和沿途十处剧情折页。末尾追加 `-- 26 63` 可只走吊索塔与双摆。`tests/swing_check.gd` 专测空中换环和落地。
- `tests/team_check.gd` 无参数检查本地六房。同一台机器启动两个实例分别追加 `-- host` 和 `-- guest`，使用真实帧率。`-- host phone` 只监听回环地址，USB 测试时执行 `adb reverse tcp:36430 tcp:36430`，手机输入 127.0.0.1 和 5832。结束执行 `adb reverse --remove tcp:36430`。发行版游戏内创建房间会随机生成房间码。
- 图形模式运行 `--resolution 1280x720 --fixed-fps 60 --script tests/page_audit.gd`，按版本输出三语截图到 build 下的 audit 目录。查阅 CLIP、MIX 和运行时错误，动画另跑 opening_check、transition_check、presentation_check 和 wheel_check。

## 0.99.18 架构与复验

- 使用 Godot 4.8 stable 6b1d9928d 编辑、测试及导出，模板使用同一提交。修改规则后运行 `python tools/rule_id.py`，再执行 `python tools/check_architecture.py`。运行时禁止新增 `Main.I`，会话字段由 SessionController 维护。
- 街区资源由 `data/room_index.json` 连接。剧情几何与事件分别由 `data/story_rooms.json` 和 `data/story_events.json` 声明。合作房间阵容、场景和同步边界取自 `data/duet_rooms.json`。
- 主线、井道、剧情、合作与回档通过会话提交。先校验准备阶段，进入同步提交后拒绝嵌套。角色物理依然读取上一帧接触。改动时保留 `tests/traverse.gd` 连续输入回放。
- 旅程保留原路径、.1 和 .2。全局按键、布局和偏好使用基础路径加 .preferences，.profile 保存当前档位。主档与备份按有效 revision 选择，.tmp 不参与恢复。备份时复制整组文件。
- 在独立检出中运行 `--headless --fixed-fps 60 --script res://tests/session_mix.gd` 及 session_check、architecture_check、save_fault_check、chapter_traverse、relay_check、backtrack_check。查看日志最后的通过计数和错误行，避免把提前退出当成通过。
- 运行图形测试前创建 .shots 目录。设备回环转发可以验证跨平台帧，不能验证无线局域网发现、路由和丢包。

## v0.99.19 开发工作台

在仓库根目录使用 Python 3.10 以上和 Godot 4.8 stable。用环境变量 `GODOT` 指向可执行文件，或将 godot4 / godot 加入 PATH。初次检出先执行 validate 导入资源。

### 从角色和机关找到实机关卡

```powershell
python tools/blockism.py validate
python tools/blockism.py find --character knot --device swing
python tools/blockism.py preview --street ch01.s26 --character knot
python tools/blockism.py gm --street ch01.s26 --character knot
python tools/blockism.py profile --character knot --device swing
```

省略街区 ID 时选中第一个符合条件的街区。find 返回稳定 ID、地标、原生阵容及机关种类。预览 PNG 保存在 build/workbench 下。profile 关闭调试面板，运行桌面图形场景，输出三个 300 帧采样窗口。采样包含启动后的首个窗口，不能推断手机帧率。

GM 仅通过编辑器脚本启动，使用独立临时目录。退出后清理本次测试旅程。GM 快捷键只在主线街区的游玩界面生效，轮盘打开时停用。联机、挑战、井道和剧情内不接受调试命令。

| 按键 | 操作 |
|---|---|
| F2 | 显示或隐藏状态面板 |
| F3 / F4 | 沿西 / 东出口进入相邻街区 |
| F5 | 召回全队 |
| F6 / F7 | 记录和恢复本房间快照 |
| F8 | 触发主控死亡，观察复活与跨角色释放 |
| F9 | 输出包含房间、席位主控、速度、生命状态、回路和常驻房间数的 JSON 行 |
| F10 | 切换四分之一速度，过门或暂停后恢复 |

### 调整模板

角色资源位于 data/characters。按现有存档顺序，dash、spring、fall、phase、chalk、knot 对应红、黄、蓝、紫、白、橙。灰只参与叙事。打开对应 .tres 的 ability 子资源可以调整冲刺时间、蓄力时间、静水范围、残影时间、描边范围与时长、系线范围与松索滞空时间。距离使用格，时间使用秒。能力种类与现有阵容保持一致，改动后同步联机指纹。

data/devices.json 定义机关的碰撞、单向穿透、环境区域、组合检测、图层和关联角色。编辑后执行 sync，生成 device_catalog.gd 和 CityPiece 的检查器枚举，并更新联机指纹。新增特殊行为仍需在机关逻辑中实现，并添加验证样本。sync 会写文件，validate 只检查源码和资源的一致性。

```powershell
python tools/blockism.py sync
python tools/blockism.py test
python tools/blockism.py test interaction_check geometry_check chapter_traverse
python tools/blockism.py network
python tools/blockism.py test --all
```

快速测试覆盖模板、制作数据、架构、存档故障、GM、双席位、轮盘、本地合作和连摆。--all 追加连续主线、反向接缝、剧情、挑战、会话、图形页面巡检和双进程联机等已登记套件。network 在本机启动两端，不能替代手机测试。每次执行的日志都在 build/workbench 的独立子目录。缺少结束标记、脚本错误、断言失败及文字巡检异常会返回非零退出码。

## v0.99.20 纸城制作台

在仓库根目录运行 `python tools/blockism.py studio`。桌面表单使用 Python 自带的 Tkinter。排练和回归使用 Godot 4.8 stable，可通过环境变量 `GODOT` 指定程序路径。命令行与桌面表单共用数据校验。制作台、排练入口和测试脚本均排除在发行包外。

### 编辑与排练

1. 在左侧选择主线任务，修改中、英、日三种标题。展开任务可以选择入场、折回、分步和完成事件。各事件的末句序号从 1 开始，指向本场景累计读完的最后一句。与上一事件相同表示本次无新增台词。首个事件设为 0 会同时取消街道上的开场预告。
2. 选择插画与入场动作。auto 根据台词选择图案，lift 轻抬纸片，unfold 展开折页，still 保持静止。阅读倍率越大停留越久。玩家开启减少动态效果后保持静止。演出沿用游戏的字幕避让、轮盘暂停、对白隐藏和跨街区续读。
3. 按 Ctrl+S 校验并保存。若文件被外部修改，先重新读取。选择台词和语言后点排练。F3 和 F4 切换台词，F5 重播，F6 切换语言。排练在临时存档中重建目标事件对应的纸层、折痕与开门状态，角色从房间入口出发。真实解法由 chapter_traverse 实走验证。
4. 点三语分镜生成离线审阅页。默认每个有台词的事件取第一句。命令行可展开到每一句，长句分段时只截图第一段。点击缩略图查看大图。
5. 在环境行为里选择参数和关联街区，保存后点击调试环境。GM 的 F9 输出场内环境、角色状态、机关计时、占用、巡查曝光与回路。修改环境参数后重新启动调试进程。

### 数据与存档

| 文件 | 使用方式 |
|---|---|
| `data/story_events.json` | 用稳定纸页 ID 关联任务、触发事件和插画。原文留在 `scripts/journey/chapter_one.json`，翻译位于 `data/ui/locales.json`。 |
| `data/side_tasks.json` | 每条旅程任务有独立键、三语标题、插画、计数来源和目标量。marks 统计不同街区刻印，folds 统计已解折页，pages 统计已完成主线任务。 |
| `data/environment.json` | 统一巡查灯锁定和衰减、雾幕退出余量和淡化时间、平台通电比例、风箱冷却与默认高度、追光等待和下落节奏。时间单位为秒，距离单位为格。 |

游戏中从错页册进入任务簿。房间临时进度跟随机关撤销，已经获得的印记留在当前旅程。给灰留位置是可选目标，走下层出口依旧可以通关。旧档的阅读上限不能证明中间每页都通关，迁移只补记能确认的最高页和留位记录。阅读解锁保持原样。

### 自动化流程

```powershell
python tools/blockism.py catalog --page ch01.page.connection
python tools/blockism.py rehearse ch01.page.connection --line 12 --language ja --capture
python tools/blockism.py storyboard --page ch01.page.layers
python tools/blockism.py storyboard --every-line
python tools/blockism.py production --headless
python tools/blockism.py production
python tools/blockism.py pack-check
```

下面的命令会修改源码数据并运行 sync。手工改动 JSON 后也要执行 sync 更新联机规则指纹。校验失败的字段不会写入。若保存后的引擎检查失败，按日志修正后重新执行 sync。

```powershell
python tools/blockism.py edit ch01.page.fold/fold motion=unfold pace=1.1
python tools/blockism.py edit goal/ch01.seals goal=8
python tools/blockism.py edit env/veil fade=0.4
```

production --headless 适用于无桌面的构建机，覆盖数据校验、三语台词队列、剧情实走、机关交互、存档故障与检查点。完整 production 还会在临时文件上操作制作台表单，并运行对白、巡查、任务簿和语言界面检查。要复验全部街区可以另跑 `python tools/blockism.py test traverse`。

pack-check 使用 Windows Desktop 与 Android 两套预设分别导出临时资源包，逐份比对六个运行时 JSON，检查工具、测试、文档与构建目录是否误入包内。命令只保留文件清单和日志，不签名、不安装。

每次测试在 `build/workbench` 下生成独立目录。production 保存 catalog.json、run.json、results.jsonl 和 Godot 日志。run.json 标明引擎、规则指纹与预期项目，results.jsonl 逐项记录进程结果和耗时。任一检查出错即返回非零状态。分镜批次的 index.html 和 JPG 放在同一目录，可整体拷贝离线审阅。

### 跨设备实测

用相同规则指纹的手机发行包创建合作或竞速房间。电脑接入同一局域网或 USB 网络共享，使用游戏显示的可达地址和当次房间码。下列命令的地址和房间码均为示例。

```powershell
godot --headless --script tests/device_peer.gd -- team 192.168.1.20 1234
godot --headless --script tests/device_peer.gd -- race 192.168.1.20 1234
```

合作中电脑客机从进房起控制黄，手机房主移动红到第一块踏板，双方保持到开桥。竞速中检查客机移动、主机状态序号和持续连接。测试结束时电脑主动离开。反向测试可按上文用 team_check 的 host phone 模式，结束后移除本次创建的端口转发。
