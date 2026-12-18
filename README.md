# 第九声钟 / The Ninth Knell: Movement Starter

A standalone Godot 4.7.2 movement room with the existing cathedral scene, C01 character rig and production run/brake code. This is a movement starter, not the full game or the combat prototype.

## 继续开发《余火长廊》

接手 Wick18C 请从 [可编辑工程 README](demos/ninth-knell-wick/18C/dev/README.md) 开始。里面有目录职责、Godot 4.7.2 运行和导出步骤，以及现行开发规范；原始提示词、设计和美术也各有目录。此入口独立于本页的 Movement Starter，不改动仓库根目录的默认场景。

## Run

1. In Godot 4.7.2, import this folder's `project.godot` and let Godot import its asset sources.
2. Open and run the project (F6 runs the opened main scene; F5 runs the configured main scene). The main scene is `MovementStage.tscn`; it uses Compatibility rendering.
3. **A / D** or **Left / Right** to move. Release to brake according to entry speed. **Q** turns in place or queues a turn after braking. This starter does not include jump or combat controls.

The simulation runs at 60 ticks per second. Full-speed movement is 312 px/s and the normal full-speed brake covers 23 px when the room boundary permits it. Short releases taper the distance using entry speed, rather than causing an acceleration on release.

## What is included

- `RunCycle.gd`: approved R9e production locomotion, including the R9c pace and brake changes plus the short-press correction.
- `Movement.gd` and `MovementStage.gd`: stripped movement-only controller and main scene. No enemy, combat or experimental move module is loaded.
- `Puppet.gd`, `Binding.gd`, character parts and `parts/skin.json`: existing 45-bone C01 rig with the wardrobe and visible scabbard/holster attachments. The shared rig initializes those attachment slots and their textures as part of the baseline silhouette; there is no combat input or attack controller.
- `Nave.gd`, `Atmos.gd`, `LanternPlan.gd`, `Art.gd`, the pruned catalog and required texture maps: the fixed cathedral room, stage layers, supports and practical lighting. Only the registered runtime images are included; unconsumed height/roughness maps and combat art are excluded.
- Two footstep WAVs, corresponding import settings, and the animation standard at `docs/2D_ANIMATION_STANDARD.md`.

For source and license notes, see [ASSET-NOTICE.md](ASSET-NOTICE.md). `ASSET-SHA256SUMS.txt` records packaged asset bytes.


### Optional constant-speed movement

The original R9e movement remains the default. In the base movement scene, press **F8** to switch profiles; if you press it while moving, the change waits until you release movement and are idle. In the optional profile, **A/D** (or the arrow keys) runs at a steady 312 px/s; hold **Shift** when starting from idle to walk at 144 px/s. Release movement to stop before changing between walk and run.

In the inspector, `optional_cruise_profile` can select `profiles/cruise_short_step.tres` for shorter animation strides without changing either speed. Leave `use_cruise_by_default` off to keep R9e as the default.

## 阶段交付 / Current milestones

查看[中文阶段交付、验收边界与复现入口](docs/阶段交付与复现.md)。根项目仍是 R9e 移动样板，F8 匀速模式保留；其他试验用独立入口，不替换主场景。
