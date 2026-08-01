# HeBo 根目录 README 设计

## 目标

为当前仓库提供一份中文根目录 README，帮助开发者在不依赖规划功能的前提下理解并启动已有的 AgentScope 服务基座与配套 Web UI。

## 事实边界

- 当前可运行内容是 `agent_service` 中基于 AgentScope 2.0 的 FastAPI 服务，以及 `web_ui` 中的 React/Vite 前端和辅助 Node 服务。
- HeBo 面向编程教学的产品设计与业务扩展仍在规划/重建中，README 不将其表述为已交付功能。
- README 只引用仓库中实际存在的命令、目录与环境变量模板；不虚构 Docker Compose、业务后端目录或端到端测试命令。

## 文档结构

1. 项目简介与当前状态说明。
2. 目录结构与各子项目职责。
3. 前置依赖和环境配置。
4. 本地启动流程：Redis、Agent Service、Web UI。
5. 访问地址和首次连接服务的说明。
6. 当前能力与计划中的 HeBo 扩展的区分。
7. 常用开发命令、相关文档和配置安全提示。

## 使用体验

读者从 README 可复制命令完成本地启动，并能明确知道：需先启动 Redis 与 Python 服务，再启动 Web UI，最后在 UI 中填入 `http://localhost:8000`。README 以中文为主，保留命令与技术名的英文原样。

## 验证

完成后检查 Markdown 文件存在、链接路径有效、命令与对应 `package.json` / `agent_service/README.md` 一致，并确认不泄露 `.env` 中的任何值。
