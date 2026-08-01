# HeBo 根目录 README Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 创建一份准确说明当前 AgentScope 基座的中文根目录 README。

**Architecture:** 以仓库根目录的 `README.md` 作为唯一入口文档，链接到现有的服务、前端和产品设计文件。所有运行指令以 `agent_service/README.md`、`agent_service/main.py` 和 `web_ui/package.json` 中的实际配置为准。

**Tech Stack:** Markdown、Python 3.11+、AgentScope 2.0、FastAPI、Redis、React、Vite、pnpm。

## Global Constraints

- 文档以中文为主，命令和技术名称保留英文原样。
- 只描述当前存在的 `agent_service`、`web_ui` 和 `.env.example`；不得将规划中的 HeBo 业务功能表述为已实现。
- 不读取、打印或提交 `.env` 中的配置值。
- 启动命令必须与已有脚本和 `agent_service/main.py` 的默认地址一致。

---

### Task 1: 编写并验证根目录 README

**Files:**
- Create: `README.md`
- Reference: `agent_service/README.md`
- Reference: `agent_service/main.py`
- Reference: `web_ui/package.json`
- Reference: `web_ui/frontend/package.json`
- Reference: `.env.example`

**Interfaces:**
- Consumes: 服务默认监听地址 `http://localhost:8000`，前端启动脚本 `pnpm dev`，前端开发服务器默认地址 `http://localhost:5173`。
- Produces: 提供项目简介、真实实现状态、目录职责、前置条件、配置方式、启动顺序、访问方式、常用命令、文档入口和安全提示的 `README.md`。

- [ ] **Step 1: 创建 README 的事实边界与目录**

写入中文标题和项目状态声明，明确这是 AgentScope 服务与 Web UI 基座；列出 `agent_service/`、`web_ui/`、`docs/` 与 `.env.example` 的职责，并把教学平台能力标注为规划中的扩展。

- [ ] **Step 2: 写入可复制的本地启动流程**

按以下顺序提供命令：

```bash
# Terminal 1: Redis
docker run --rm -p 6379:6379 redis:7

# Terminal 2: AgentScope 服务
cd agent_service
uv pip install "agentscope[full]"
python main.py

# Terminal 3: Web UI
cd web_ui
pnpm install
pnpm dev
```

补充 `.env.example` 的复制方式、浏览器地址 `http://localhost:5173`，以及在 Web UI 的 Setup 页面填写 `http://localhost:8000` 的步骤。

- [ ] **Step 3: 写入开发命令、文档入口与安全提示**

加入与 `web_ui/package.json` 一致的 `pnpm dev`、`pnpm build` 和 `pnpm format:check`；链接 `agent_service/README.md`、`docs/产品设计文档.md` 和 `.env.example`。提示开发者不得提交 `.env` 或任何真实 API Key。

- [ ] **Step 4: 验证 Markdown 与事实一致性**

Run:

```powershell
rg -n "agent_service|web_ui|localhost:8000|localhost:5173|pnpm dev|\.env" README.md
git diff --check -- README.md
```

Expected: README 包含所有必需的启动信息，且 `git diff --check` 不报告空白错误。

- [ ] **Step 5: 提交文档变更（仅在用户要求提交时）**

```bash
git add README.md docs/superpowers/specs/2026-08-01-root-readme-design.md docs/superpowers/plans/2026-08-01-root-readme.md
git commit -m "docs: add project readme"
```

