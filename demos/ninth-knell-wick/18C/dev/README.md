# 《第九声钟·余火长廊》接手入口

**Wick18C 是此交接工程的唯一默认版本。** 用 Godot 4.7.2 直接打开 [game/project.godot](game/project.godot)，按 **F5** 进普通玩家入口；主场景为 game/Knell.tscn。不替换仓库旧入口、R9e、F8、皮肤或已发布试玩。Wick19 未通过，不加载也不作为默认。

## 目录及职责

~~~text
demos/ninth-knell-wick/18C/
├── README.md                    原发布、试玩操作与可编辑工程入口
├── playable/                    原发行试玩的ZIP分片，不是源码
├── evidence/                    已发布高低两路原关键图与实机片
├── source/                      原发行源码归档，保留供校验
└── dev/                         可直接打开、编辑和导出的项目
    ├── README.md                目录、运行、改动位置和未覆盖范围
    ├── game/                    Godot项目，res:// 根
    │   ├── project.godot        输入、渲染和默认场景配置
    │   ├── Knell.tscn / Knell.gd 主场景和真实输入驱动
    │   ├── Gallery.gd 等脚本     场景装配、关卡、机关、角色与存档
    │   ├── catalog.json         场景图集ID、贴图和渲染参数映射
    │   ├── textures/            运行贴图与对应已有法线等材质通道
    │   ├── parts/               C01角色分件与skin.json绑定
    │   ├── rig/                 供体采样、姿势、绑定和相位设置
    │   ├── shaders/             Godot角色、材质和环境着色器
    │   ├── sound/               游戏反馈及环境音资源
    │   └── docs/                动画规范原文、引擎和字体许可
    ├── prompts/
    │   ├── 开发规范.md           现行开发口径和验收优先级
    │   └── original/            用户原词与生成词，原字节留档
    ├── design/
    │   ├── README.md            世界、现行样本与未验边界
    │   ├── diagrams/            现行交接路线示意，非全地图
    │   └── history/             已有阶段资料及19未通过说明
    ├── art-source/
    │   ├── README.md            母版、表映射、许可和处理入口
    │   ├── licenses/            供体许可原件
    │   └── wick19-unaccepted/   两张原子美术原图，res://不引用
    └── tools/                   本地导出脚本与原有回归检查
~~~

## 运行、导出与试玩

使用 **Godot 4.7.2 stable**，安装同版 Web 导出模板。在本目录执行：

~~~sh
godot --version
godot --headless --path game --editor --import --quit
godot --path game
./tools/build.sh
python3 -m http.server 8712 --bind 127.0.0.1 --directory build/web
~~~

也可在编辑器选择 Web 预设。浏览器开 http://127.0.0.1:8712/，不要双击 HTML。不同构建环境重导不保证与发行 PCK 字节相同。A/D 移动，Ctrl+A/D慢走，空格跳，Q收放武器，J连斩，I格挡，K枪反，E场景交互。归灯处V存档，开局C恢复，R从头且不抹档。Web恢复须同浏览器资料、协议、地址与端口；不能外推到 file://。

## 要改什么，先去哪

- **地图**：先 [设计索引](design/README.md)；开场装配和灯光 game/Gallery.gd、流程 game/Knell.gd；病廊 game/WarmWard.gd、证席 game/ShadowSeat.gd、书记与押存 game/VerdictDesk.gd 和 game/CustodyRoom.gd；捷径 game/RecordStair.gd，归灯存档 game/ReturnLamp.gd。走过真实踏面与门槛、观察结果并折返，不把可触发当走通。
- **动画**：先读 [制作规范原文](game/docs/2D_ANIMATION_STANDARD.md)；移动从 game/Motion.gd、game/RunCycle.gd、game/LowWalk09.gd 和 game/LowCarry09.gd 开始；战斗看 game/SourceFKArm09.gd、game/SourceStrike.gd、game/ComboDonor.gd；game/Puppet.gd、game/Binding.gd 与 game/Blade.gd 接骨骼/网格/握柄。
- **替换美术**：看 [美术索引](art-source/README.md)。场景通过 game/Art.gd 查 game/catalog.json；角色通过 game/parts/skin.json。换图先核 alpha、原尺寸、UV、贴图通道、尺度和遮挡。保留必要的 .import（资源导入参数，不等于缓存），不要移动文件却留下旧 res:// 引用。
- **验证**：先无档开 F5，测高处取火和地面不取两支；机关改动验受阻、同场反馈与返回；存档改动用真实键在相同地址/浏览器复验。现有固定输入逻辑检查：godot --headless --path game --script "$PWD/tools/IntegrationAudit.gd"。无头通过不签画面或人类首次试玩。

唯一现行口径是 [prompts/开发规范.md](prompts/开发规范.md)；原始提示与历史不再重复执行。不要把第三方/私有参考附件、凭据、浏览器资料、.godot 缓存、临时导出、录像原包或分片、重复调试产物和未验脚本加入源码。中文提交说明改动与真实验收范围。
