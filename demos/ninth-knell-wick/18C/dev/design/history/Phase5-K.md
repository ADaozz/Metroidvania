# Wick-09 Phase 5 · 四种K结果及连贯实机

- 基线：Phase4-E 62344d71 与 H 攻击，不改既有步态、I格挡与J三刀；08/main不写。Phase5录制构建为 80ee647a5b7c53d7526728e670993e23e804cf27b6aa51cc5db8c1637e329e42。先前合时两向录制是 0c454fe1，区别仅 TestRun.gd 的重放带/记录。
- 本试验用虚构游戏武器模型的变换取游戏空间射线，取消旧掌心补判。双向成功时起点在游戏判定框外，不代表贴到敌袍像素。命中结果由同一敌人生命与受击状态查证。合时使蓄势中断，普通命中不进入 broken，无目标没有HP变化，K起手被敌打断时没有shot。
- 此冻结证据候选的 Phase5 还是QA选择的版本（strictk）；实际操作带均只输按键边沿与移动，不改AI、敌方生命或坐标。不能说独立玩家正式入口默认启用。
- 试玩输入为原始规则（A/D移动、Q拔刀、K反制、I格挡、J连斩）。回放路径：Node qa/Capture03.mjs C03-five-new <tape> <ms>，同工作区已校验 Godot 4.7.2 Web+Chromium。
- 带：kprobe_133_strictkphase4carryfkp09raw:177:1:128:142,149；kprobekfar_108_strictkphase4carryfkp09raw:151:1:102:117,125；kprobe_137_strictkphase4carryfkp09raw:177:1:130:142,143,153；kroute_128_325_282_269_275_strictkphase4carryfkp09raw:435:2:81:137,145,293,333,351,379,427。
- 主画无玩家攻击效果，敌人本身的附色/响前预警属于旧游戏画面；视频无音轨，只记日志触发，不签听感。60Hz实测逻辑；短片60画面/秒，整条30画面/秒，均原速及同采样¼，未补帧。额外不用作视频的原PNG有其真实tick。
