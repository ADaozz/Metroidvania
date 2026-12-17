# 第九声钟 · 余火长廊（独立试玩 02）

这是单独的可玩短篇，不替换仓库默认启动场景或 F8 匀速移动。03 尚未纳入；持刀手的实际握持、部分落地动作、近身遮挡及敌人变化仍未最终验收。

## Godot 源码与素材

解压 [The-Ninth-Knell-Source-02.zip](The-Ninth-Knell-Source-02.zip) 到独立目录，用 **Godot 4.7.2** 导入 `wick/project.godot`，按 F5。压缩包含代码、场景、材质、角色分件、武器与图集、音频、许可、中文设计及复跑说明；工程没有取用 B 站参考片中的图像或声音。项目资产并未因上传而增授再分发许可，第三方引擎与字体许可见包内。

## 离线试玩

把 [分卷 00](Playable-02.zip.part-00) 与 [分卷 01](Playable-02.zip.part-01) 下载到同一目录。Windows 命令提示符运行：

```bat
copy /b Playable-02.zip.part-00+Playable-02.zip.part-01 The-Ninth-Knell-Playable-02.zip
```

macOS/Linux：
```sh
cat Playable-02.zip.part-00 Playable-02.zip.part-01 > The-Ninth-Knell-Playable-02.zip
```

解压后用 Chromium/Chrome 打开 `The-Ninth-Knell-Wick.html`，无需联网或服务器。A/D 移动、空格跳跃、J 连斩、K 枪反、L 冲步、F2 骨骼、R 重开。离线包于 Chromium 验证真实按键、三段命中、首杀和重开。

## 实机与复验材料

- [24 秒实机视频](Knell-Rig-60fps.mp4)：1280×720，1,440 个连续 Godot Web 渲染帧，右上是同步骨骼。音频以同一局的事件表配项目音源复混；并非实时性能成绩。
- [证据 00](Evidence-02.zip.part-00)、[证据 01](Evidence-02.zip.part-01)、[证据 02](Evidence-02.zip.part-02)：按编号二进制拼接为 `Knell-Evidence-02.zip`，内含 18 张原始 PNG、逐帧动作状态和事件。
- 复跑入口、控制测试与适用范围见源码包内的 README 和 `evidence/`。

| 文件 | SHA-256 |
| --- | --- |
| The-Ninth-Knell-Source-02.zip | `619524325228dbdd42443cbeb2a5dedaddaa26c3a0ad6abc0068abdfa5b219bb` |
| The-Ninth-Knell-Playable-02.zip（合并后） | `a419916997a56ed6eec3f70b34031d20e3da2f46d56a248bad256728306b2892` |
| Knell-Evidence-02.zip（合并后） | `3aa239765056139976bb8f35b9a2d4f70fd42009723ab48d6b2ad70c469c1495` |
| Knell-Rig-60fps.mp4（仓库压缩版） | `fc9961a41dea3cfd843d8b8805f012d8440c77248fd0fa7776962a266e2b81ee` |
