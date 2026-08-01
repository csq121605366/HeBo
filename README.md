# HeBo（河博）

> 面向编程课程的 AI 教学智能体工作台。

## 当前状态

本仓库目前提供可运行的 [AgentScope 2.0](https://docs.agentscope.io/) 服务基座和配套 Web UI。它可用于体验多租户、多会话的智能体服务，以及聊天、凭证、知识库、MCP、Skill 和计划任务等 AgentScope 能力。

HeBo 的教学业务能力（课程、课堂互动、实验沙箱、学情分析等）仍在设计与重建阶段，尚未作为本仓库可交付功能实现。产品方向和技术设计见 [产品设计文档](docs/产品设计文档.md)。

## 目录结构

```text
.
├── service/                # 基于 FastAPI 的 AgentScope 服务入口（端口 5000）
│   ├── main.py
│   ├── start.bat           # Windows 一键启动脚本（使用 .venv 的 Python）
│   ├── .venv/              # 已安装 agentscope[full]==2.0.5 的虚拟环境
│   └── README.md
├── web/                    # pnpm workspace
│   ├── frontend/           # React 19 + Vite 的 AgentScope Web UI（端口 5001）
│   └── backend/            # 为前端提供 /api 代理目标的 Express 服务（端口 5002）
├── docs/                   # 产品、调研与工程设计文档
└── .env.example            # HeBo 后续业务扩展的配置模板
```

## 前置条件

- Python 3.11 或更高版本（当前 `.venv` 使用 Python 3.14）
- Node.js 20 或更高版本，以及 [pnpm](https://pnpm.io/)
- Redis 7（本地安装或 Docker）
- [uv](https://docs.astral.sh/uv/)（用于管理 `.venv` 依赖，已安装）

可选：如需在 AgentScope 服务中启用高德地图 MCP，准备 `AMAP_API_KEY`。

## 端口分配

| 服务 | 端口 | 说明 |
| --- | --- | --- |
| AgentScope 服务（service） | 5000 | FastAPI 智能体服务，前端默认连接地址 |
| Web 前端（web/frontend） | 5001 | Vite 开发服务器，自动连接 5000 |
| Web 后台（web/backend） | 5002 | Express 辅助服务（`/api/health`） |

## 本地启动

以下三个进程需要分别在独立终端中运行。

### 1. 启动 Redis

```bash
docker run --rm -p 6379:6379 redis:7
```

若已在本机安装 Redis，也可以使用本机服务；当前 Agent Service 默认连接 `localhost:6379`。

### 2. 启动 AgentScope 服务

服务代码位于 `service/` 目录，依赖已安装在 `service/.venv` 中。

**方式一：一键启动（推荐，Windows）**

双击 `service/start.bat`，或在 PowerShell 中执行：

```powershell
cd service
.\start.bat
```

**方式二：手动指定虚拟环境 Python**

```powershell
cd service
.\.venv\Scripts\python.exe main.py
```

> 注意：请勿直接使用系统 `python main.py`。系统 `python` 可能指向 Windows Store 占位符，无法找到已安装的 agentscope 包。

服务启动成功标志：

```
INFO:     Uvicorn running on http://0.0.0.0:5000 (Press CTRL+C to quit)
INFO:     Application startup complete.
```

**首次安装依赖（仅在 `.venv` 损坏或重建时需要）**：

```powershell
cd service
uv pip install --python .venv\Scripts\python.exe "agentscope[full]==2.0.5"
```

可选的 MCP 配置通过进程环境变量传入。例如在 PowerShell 中：

```powershell
$env:AMAP_API_KEY = "your-amap-key"
.\.venv\Scripts\python.exe main.py
```

### 3. 启动 Web UI

在新的终端中，从仓库根目录执行：

```bash
cd web
pnpm install   # 首次运行需要
pnpm dev
```

该命令会同时启动：

- React/Vite 前端：`http://localhost:5001`
- Express 辅助服务：`http://localhost:5002`（健康检查：`/api/health`）

### 4. 访问应用

打开 `http://localhost:5001` 即可直接进入 Web UI，无需手动配置。

前端默认连接 `http://localhost:5000` 的 AgentScope 服务，默认用户标识为 `default-user`。如需修改服务地址或用户名，可访问 `/setup` 页面调整，设置会保存在浏览器 `localStorage` 中。

## 配置说明

[.env.example](.env.example) 是 HeBo 后续业务服务的配置参考，包含数据库、JWT、LLM（百炼）、Judge0 和文档解析等字段。当前的 `service/main.py` 不会自动加载 `.env`；它只直接读取运行进程已设置的环境变量（如 `AMAP_API_KEY`）。

如需为后续开发准备本地配置，可复制模板，但不要将 `.env` 或任何真实凭证提交到版本库：

```powershell
Copy-Item .env.example .env
```

## 当前可用能力

- AgentScope 多租户、多会话智能体服务
- Redis 存储、工作区管理与内存消息总线
- AgentScope 聊天、凭证、知识库、MCP、Skill 与计划任务界面
- 默认 Playwright MCP；可选高德地图 MCP
- 前端自动连接后端服务，无需手动 Setup

> 注：AgentScope 2.0.5 release 不含 `agentscope.app.hub` 模块，前端 `/hub` 资源浏览页暂不可用。MCP 和 Skill 仍可通过 `/mcp`、`/skill` 管理页配置。

## 开发命令

在 `web/` 目录执行：

| 命令 | 说明 |
| --- | --- |
| `pnpm dev` | 同时启动前端（5001）和后台（5002） |
| `pnpm dev:frontend` | 仅启动 Vite 前端 |
| `pnpm dev:backend` | 仅启动 Express 辅助服务 |
| `pnpm build` | 构建前端和辅助服务 |
| `pnpm format:check` | 检查 Prettier 与前端 ESLint 格式 |

在 `service/` 目录执行：

| 命令 | 说明 |
| --- | --- |
| `.\start.bat` | 使用 `.venv` 的 Python 启动 AgentScope 服务 |
| `.\.venv\Scripts\python.exe main.py` | 等价于上者，手动指定解释器 |

## 相关文档

- [Agent Service 使用说明](service/README.md)
- [HeBo 产品设计文档](docs/产品设计文档.md)
- [竞品与技术调研](docs/竞品与技术调研.md)
- [环境变量模板](.env.example)

## 安全提示

- 不要提交 `.env`、API Key、令牌或任何生产环境凭证。
- `.env.example` 只能包含占位符；新增配置项时请同步更新该文件。
- 在将服务暴露到公共网络前，应补充鉴权、CORS 限制和生产级 Redis/向量存储配置。
- `service/.venv/` 不应提交到版本库。
