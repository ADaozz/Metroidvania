# 《第九声钟·余火长廊》Wick18C
**接手开发：[可编辑项目入口与目录职责](dev/README.md)**。Godot 4.7.2 直接打开 [dev/game/project.godot](dev/game/project.godot)，无需从源码归档解包。原试玩和旧入口不变。

本目录是独立试玩归档，不改变仓库默认入口、R9e 或 F8。相对已交的 Wick17E，首闸后用现有石材与小灯标明第一处真实高台，并把旧指令改为「高处有余火，地面可通行」。地面路线、判定、碰撞与 v1 存档格式不变。
 
## 游玩
在本目录校验 `sha256sum -c SHA256SUMS`（macOS 可用 `shasum -a 256 -c SHA256SUMS`）。拼接并解压：
 
```sh
cat playable/Wick18C-Local-HTTP.zip.part-* > Wick18C-Local-HTTP.zip
echo '0e76ba1ebd5c4d98d17cacfe67a7275c4f08b1d76857ca15fb7f27b6490686fd  Wick18C-Local-HTTP.zip' | sha256sum -c -
unzip Wick18C-Local-HTTP.zip -d Wick18C
python3 -m http.server 8712 --bind 127.0.0.1 --directory Wick18C/web
```
 
Windows Cmd 可用 `copy /b playable\Wick18C-Local-HTTP.zip.part-00+playable\Wick18C-Local-HTTP.zip.part-01+playable\Wick18C-Local-HTTP.zip.part-02 Wick18C-Local-HTTP.zip`，再解压，用 `py -m http.server 8712 --bind 127.0.0.1 --directory Wick18C/web`。在浏览器打开 `http://127.0.0.1:8712/index.html`，不要直接双击 HTML。
 
A/D 移动，Ctrl+A/D 慢走，空格跳。Q 收放武器，J 连斩，I 格挡，K 枪反，E 操作场景。归灯处 V 存档；开局 C 恢复；R 从头、不擦除档。恢复需要同一浏览器资料、同一地址和端口。
 
## 从源码构建
解压 `source/Wick18C-Source.tar.gz`，Godot 4.7.2 打开 `wick/project.godot`。安装同版本 Web 导出模板。按下列命令从源导入并导出，或在编辑器选择同名 Web 预设：
 
```sh
mkdir -p web
godot --headless --path wick --editor --import --quit
godot --headless --path wick --export-release Web "$(pwd)/web/index.html"
```
 
源归档含游戏脚本、场景、材质贴图、游戏音频、字体与导入设定；不含调试数据、浏览器会话或用户参考素材。动画规范及 Godot / 字体许可见 `wick/docs`；剑击动作的部分关节与相位源自 Quaternius Universal Animation Library 2（CC0），以游戏内 2D 适配数据随源交付，不附外部参考原视频。随包冻结 PCK SHA256：`cdf300ab4975e7c2c4449195dd6df1de63e7868c5e4be1946f1e08ef2811d598`；重建不承诺字节哈希一致。
 
## 同版实机
视频左为高路、右为地面，从普通入口以固定物理输入重演，各取真实连续画面，非盲玩；高路取余火，地面可通且不触发坛火回响。另在同一正式包验证普通入口键盘、低路不取余火可抵终局，以及同源的 17E 存档样本可由 C 恢复。本证据不承诺完整地图、所有存档或用户设备帧率。
