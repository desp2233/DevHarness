# 本地运行记录

验证日期：2026-11-18

- Python 3.12.7，DevHarness 0.18.8，项目内 .venv。
- DeepSeek / deepseek-chat 真实对话成功：DEVHARNESS_OK。
- 工具闭环成功：read_file 读取 src/devharness/_version.py，返回 0.18.8（2 次模型调用，1 次工具调用）。
- HTTP 服务 http://127.0.0.1:8081/api/v1/health 返回 healthy=true。
- tests/test_config.py 与 tests/test_interaction.py：37 passed。
- 沙箱内服务测试未完成；不代表完整测试套件通过。

在此目录打开 PowerShell：

```powershell
.\run-local.ps1
.\run-local.ps1 --once '解释这个项目的架构'
.\run-local.ps1 serve --host 127.0.0.1 --port 8081
```

接口文档：http://127.0.0.1:8081/docs

配置位于 .local-state/devharness/config.toml，此目录已加入 .gitignore。
密钥仅保存在本地配置，请勿提交或展示该文件，建议替换曾在聊天中发送的密钥。
DeepSeek 接口文档：https://api-docs.deepseek.com/quick_start/agent_integrations/
