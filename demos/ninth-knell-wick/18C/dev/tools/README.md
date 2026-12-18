# 开发工具

- build.sh：从 game/ 真导入并使用现有 Web 预设，输出 build/web。需要 Godot 4.7.2 stable 和同版 Godot Web 导出模板，不下载依赖、不会变更已发行包。
- IntegrationAudit.gd：三种固定输入的首闸、交战、高低路线与真实结局，跟真人游玩/渲染分开。调用：godot --headless --path game --script "$PWD/tools/IntegrationAudit.gd"。
- ArchiveInteractionAudit.gd：阶路/交互的原生检查，不是画面测试。
- ReturnContract.gd：**会写测试存档，不能在现有玩家数据目录直接运行。** 只在独立用户数据或一次性系统账号运行。Linux 示例：先创建空临时目录，再用 XDG_DATA_HOME=<此空目录> 调用 Godot。故意输入破损 JSON 时引擎会打出一条预期解析错误；以退出码0及 RETURN CONTRACT 收据为通过，不能把其他错误忽略。
