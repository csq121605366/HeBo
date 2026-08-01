# 基于 AgentScope Examples 全量重构 Spec

## Why

用户要求删除现有应用代码，下载 `examples/agent_service`（FastAPI 后端）与 `examples/web_ui`（React 前端）作为新基座，将 HeBo 所有功能基于这两份示例代码重新开发。现有 HeBo 后端入口（`main.py` + `api/` + `agents/`）与前端 `src/` 将被替换；可复用业务模块（`models/` + `services/` + `workers/` + `utils/` + `schemas/`）作为库保留，被新入口 import。这样既遵循"基于 examples 开发"的指令，又不丢失 HeBo 核心业务能力（PostgreSQL 19 表、Socket.io 课堂、Judge0 判题、MinerU 解析、pg_sorted_heap 图索引）。

## What Changes

### 删除（应用入口与胶水代码）

- **删除** `backend/app/main.py`（现有 FastAPI 入口，将基于 examples 重写）
- **删除** `backend/app/api/`（现有 9 个路由文件：auth/admin/chat/classroom/kb/sandbox/students/teachers）
- **删除** `backend/app/agents/`（现有 6 个手写 agent：qa/lecture/exercise/lab/assessment/guide，将迁入 AgentScope SubAgentTemplate）
- **删除** `frontend/src/`（整体替换为 `examples/web_ui/frontend/src/`）
- **删除** `frontend/index.html`、`frontend/vite.config.ts`、`frontend/tsconfig*.json`、`frontend/package.json`（被 examples 的对应文件取代）
- **废弃** 之前的 `embed-agentscope-service-team` spec（不再走"挂载子应用"路径，改为"以 examples 为基座"）

### 保留（可复用业务模块，作为库被新入口 import）

- **保留** `backend/app/models/`（19 个 SQLAlchemy 模型：User/Course/Class/Material/MaterialChunk/KnowledgeBase/KnowledgeDocument/KnowledgeChunk/KnowledgeFact/Lecture/Exercise/ExerciseAttempt/LearningPath/LabTask/SandboxSession/ClassSession/ClassroomActivity/ClassroomResponse/ChatMessage/MasteryRecord/SystemSetting/Job）
- **保留** `backend/app/schemas/`（Pydantic v2 schema，对应 models）
- **保留** `backend/app/services/`（auth/classroom_ws/graph_index/judge0/kb_store/llm/material_parser/mineru/rag）
- **保留** `backend/app/workers/`（cleanup/generation/kb_parsing/parsing）
- **保留** `backend/app/utils/security.py`（JWT 工具，新鉴权中间件复用）
- **保留** `backend/app/config.py`、`backend/app/database.py`、`backend/app/deps.py`（配置/数据库/依赖注入）
- **保留** `backend/pyproject.toml` 的 `[project.optional-dependencies].phase2` 中 `openai>=1.50`、`rq>=1.16`（删除 `langchain`/`langgraph`）
- **保留** `frontend/public/`、`frontend/.env`（如有）

### 新增（基于 examples 扩展）

- **新增依赖** `agentscope[full]>=2.0.2` 到 `backend/pyproject.toml` 的 `[project.dependencies]`
- **新增** `backend/app/main.py`（基于 `examples/agent_service/main.py` 重写）：构造 AgentScope FastAPI app，复用 `RedisStorage` + `RedisMessageBus`（指向现有 Redis）+ `LocalWorkspaceManager` + `CollectionPerKbManager`（Qdrant in-memory 或外置），注册 6 个 `SubAgentTemplate` + hebo-leader，挂载 JWT 中间件，挂载 HeBo 业务路由（`/api/auth`、`/api/courses`、`/api/classroom`、`/api/kb`、`/api/sandbox`、`/api/teachers`、`/api/students`、`/api/admin`、`/api/chat` 兼容前端口）
- **新增** `backend/app/agentscope_auth.py`：JWT 鉴权 ASGI 中间件，解析 HeBo JWT → 注入 `X-User-ID` header
- **新增** `backend/app/agentscope_templates.py`：6 个 `SubAgentTemplate`（qa/lecture/exercise/lab/assessment/guide）+ leader system_prompt
- **新增** `backend/app/agentscope_tools.py`：将 HeBo 业务能力封装为 `ToolBase`，注入 agent toolkit：
  - `CourseQueryTool`：查询 PG 课程/班级/学生
  - `RAGSearchTool`：调用 `services/rag.py` 双库检索
  - `Judge0RunTool`：调用 `services/judge0.py` 判题
  - `MineruTriggerTool`：触发 `services/mineru.py` 解析
  - `MasteryQueryTool`：查询 `MasteryRecord` 学情
- **新增** `backend/app/agentscope_routes.py`：将 HeBo 业务路由（auth/courses/classroom/kb/sandbox/teachers/students/admin）整合为 `APIRouter`，挂载到 AgentScope app 的 `/api` 前缀
- **新增** `backend/app/agentscope_socketio.py`：保留 Socket.io ASGI app（`services/classroom_ws.py`），挂载到 `/socket.io` 路径
- **新增** `frontend/`（整体基于 `examples/web_ui/`）：pnpm monorepo，`frontend/` + `backend/`（占位 Express），但 HeBo 实际后端是 Python `backend/app/main.py`，前端 `frontend/` 直连 8000 端口
- **新增** `frontend/src/pages/` 扩展：在 examples 的 chat/credential/knowledge/schedule/setup 基础上，新增 HeBo 业务页面：
  - `login/` + `role-select/`：JWT 登录 + 角色选择
  - `admin/`：AdminLayout/Users/Models/Monitoring/Sandbox
  - `teacher/`：Dashboard/Courses/Materials/Exercises/Labs/Students/Analytics/Classroom/Workspace
  - `student/`：Courses/JoinClass/Classroom/Lab/Workspace/Profile
  - `common/`：KnowledgeBase（已有，扩展 HeBo KB）/Settings
- **新增** `frontend/src/lib/socket.ts`：复用 HeBo 现有 Socket.io 客户端
- **新增** `frontend/src/lib/monaco.tsx`：Monaco Editor 包装（实验沙箱用）
- **新增** `frontend/src/lib/echarts.tsx`：ECharts 包装（学情可视化）
- **新增** `frontend/package.json` 扩展依赖：`socket.io-client`、`@monaco-editor/react`、`echarts`、`zustand`（与 examples 的 Context/hooks 并存）

### 调整

- **BREAKING**：前端路由从 `react-router-dom@6` 升级到 `@7`（examples 用 7.15.1），所有路由重写
- **BREAKING**：前端 UI 库从自定义组件切换到 `shadcn` radix-nova（examples 默认）
- **BREAKING**：前端状态管理从 `zustand` 切换到 React Context + hooks（examples 模式），但 `zustand` 可保留用于复杂状态
- **BREAKING**：前端构建从 `Vite 5` 升级到 `Vite 8`（examples 用 8.0.12）
- **BREAKING**：前端 React 从 `18` 升级到 `19`（examples 用 19.2.6）
- **BREAKING**：后端入口从 HeBo 自写 `main.py` 切换到 `examples/agent_service/main.py` 模式，但保留所有 HeBo 业务模块作为库
- **保留** 现有 PostgreSQL（19 表）+ Redis（缓存 + Socket.io + RQ）+ MinIO（如有）

## Impact

- **Affected specs**：
  - `complete-remaining-phases`：业务功能保留，但实现位置变更（agents → SubAgentTemplate，api → agentscope_routes）
  - `refactor-with-agentscope`：被本 spec 取代
  - `embed-agentscope-service-team`：被本 spec 取代（从"挂载子应用"改为"以 examples 为基座"）
- **Affected code**：
  - **删除**：`backend/app/main.py`、`backend/app/api/*`、`backend/app/agents/*`、`frontend/src/*`、`frontend/index.html`、`frontend/vite.config.ts`、`frontend/tsconfig*.json`、`frontend/package.json`
  - **保留**：`backend/app/{models,schemas,services,workers,utils}/`、`backend/app/{config,database,deps}.py`、`backend/pyproject.toml`（修改）、`backend/tests/`、`frontend/public/`、`frontend/.env`
  - **新增**：`backend/app/main.py`（重写）、`backend/app/agentscope_{auth,templates,tools,routes,socketio}.py`、`frontend/`（整体替换为 examples/web_ui 结构 + HeBo 扩展）
- **基础设施**：复用现有 PostgreSQL + Redis，无新增服务
- **数据迁移**：现有 PG 数据（19 表）保留不动；现有 ChatMessage 表与 AgentScope RedisStorage 消息双轨（PG 持久化 + Redis 会话）；现有 Redis key 命名空间由 AgentScope 内部管理（需实测是否冲突）
- **测试**：现有 `backend/tests/` 全部保留并继续通过；新增针对 agentscope 模块的测试

## ADDED Requirements

### Requirement: 后端入口基于 examples 重写

系统 SHALL 删除现有 `backend/app/main.py` 与 `backend/app/api/`、`backend/app/agents/`，基于 `examples/agent_service/main.py` 模式重写 `backend/app/main.py`，整合 AgentScope Service + HeBo 业务路由 + Socket.io。

#### Scenario: 服务启动

- **WHEN** 运行 `python -m app.main` 或 `uvicorn app.main:app`
- **THEN** FastAPI 应用启动，监听 8000 端口
- **AND** AgentScope Service 端点（`/chat`、`/sessions/{id}/stream`、`/agent`、`/credential`、`/sessions`、`/schedule`、`/workspace/mcp`、`/workspace/skill`）可用
- **AND** HeBo 业务端点（`/api/auth/*`、`/api/courses/*`、`/api/classroom/*`、`/api/kb/*`、`/api/sandbox/*`、`/api/teachers/*`、`/api/students/*`、`/api/admin/*`、`/api/chat/*`）可用
- **AND** Socket.io 端点（`/socket.io`）可用
- **AND** 健康检查（`/health`、`/health/db`）可用

#### Scenario: Redis 复用

- **WHEN** 现有 Redis 已被 Socket.io / RQ / 缓存使用
- **THEN** AgentScope `RedisStorage` 与 `RedisMessageBus` 使用同一 Redis 实例
- **AND** 现有 Redis 使用方（Socket.io AsyncRedisManager、RQ 队列）不受影响

### Requirement: JWT 鉴权中间件

系统 SHALL 提供 `JWTAuthMiddleware`（ASGI 中间件），解析 HeBo JWT → 注入 `X-User-ID` header，对接 AgentScope Service 的鉴权占位。

#### Scenario: 已登录用户访问 AgentScope 端点

- **WHEN** 客户端携带有效 JWT 访问 `/chat` 或 `/sessions/{id}/stream`
- **THEN** 中间件解析 JWT，提取 `sub`（user_id），注入 `X-User-ID` header
- **AND** AgentScope Service 将请求归属于此 user_id

#### Scenario: 未认证访问

- **WHEN** 客户端未携带 JWT 或 JWT 无效访问 `/chat`
- **THEN** 中间件返回 401 Unauthorized

#### Scenario: HeBo 业务端点与 OpenAPI 文档豁免

- **WHEN** 请求路径为 `/api/auth/login`、`/api/auth/register`、`/docs`、`/openapi.json`、`/health`
- **THEN** 中间件透传，不要求 JWT

### Requirement: 6 个 Worker 模板注册

系统 SHALL 在 `backend/app/agentscope_templates.py` 中注册 6 个 `SubAgentTemplate`，对应 HeBo 现有 6 个 agent 的能力边界，复用现有 `services/` 与 `models/` 模块。

#### Scenario: 模板类型枚举

- **WHEN** Leader 调用 `AgentCreate` 工具
- **THEN** `subagent_type` 枚举包含：`qa`、`lecture`、`exercise`、`lab`、`assessment`、`guide`、`default`、`explorer`（来自 examples）

#### Scenario: qa 模板配置

- **WHEN** Leader 派生 `subagent_type=qa` 的 worker
- **THEN** Worker system_prompt 引导其作为高校编程课程答疑助手，使用苏格拉底式引导
- **AND** Worker toolkit 包含 `RAGSearchTool`（调用 HeBo 双库检索）+ `CourseQueryTool`（查询课程数据）+ 百炼内置工具（web_search/web_extractor/code_interpreter）
- **AND** `react_config.max_iterations=10`

#### Scenario: assessment 模板只读

- **WHEN** Leader 派生 `subagent_type=assessment` 的 worker
- **THEN** Worker `permission_context` 使用 `PermissionMode.EXPLORE`（只读）
- **AND** Worker toolkit 包含 `MasteryQueryTool`（查询学情，只读）

### Requirement: Leader 智能体编排

系统 SHALL 注册默认 Leader 智能体（`hebo-leader`），system_prompt 引导其根据用户请求类型派生对应 worker。

#### Scenario: 用户提问

- **WHEN** 用户通过 `POST /chat` 发送「请讲解 BST 删除操作」
- **THEN** Leader 调用 `TeamCreate` 创建团队
- **AND** Leader 调用 `AgentCreate(subagent_type="qa", ...)` 派生 qa worker
- **AND** Worker 完成后通过 `TeamSay` 回报，Leader 汇总返回

#### Scenario: 简单问候

- **WHEN** 用户发送「你好」
- **THEN** Leader 直接回复，不派生 worker

### Requirement: HeBo 业务能力封装为 Tool

系统 SHALL 在 `backend/app/agentscope_tools.py` 中将 HeBo 核心业务能力封装为 `ToolBase` 子类，通过 `extra_agent_tools` 工厂注入到对应 agent 的 toolkit。

#### Scenario: RAGSearchTool

- **WHEN** qa worker 调用 `RAGSearchTool(query="BST 删除")`
- **THEN** 工具内部调用 `services/rag.py` 的 `hybrid_rag(db, user_id, course_id, query)`
- **AND** 返回 `ToolChunk`，content 为命中的 chunk 列表（含 snippet/score/source_type）

#### Scenario: Judge0RunTool

- **WHEN** lab worker 调用 `Judge0RunTool(code="...", language="python", test_cases=[...])`
- **THEN** 工具内部调用 `services/judge0.py` 的 `run_code(...)`
- **AND** 返回执行结果（stdout/stderr/status）

#### Scenario: MineruTriggerTool

- **WHEN** worker 调用 `MineruTriggerTool(doc_id="...")`
- **THEN** 工具触发 `services/mineru.py` 解析，返回 job_id

### Requirement: HeBo 业务路由整合

系统 SHALL 在 `backend/app/agentscope_routes.py` 中将 HeBo 现有 9 个 API 路由文件整合为 `APIRouter`，挂载到 AgentScope app 的 `/api` 前缀，复用现有 `services/` 与 `models/`。

#### Scenario: 路由可用

- **WHEN** 重构完成后访问 `GET /api/courses`
- **THEN** 返回课程列表（来自 PG `Course` 表）
- **AND** 路由实现复用现有 `models/course.py` + `schemas/course.py`

#### Scenario: 现有前端兼容

- **WHEN** 现有前端（重构后）调用 `/api/auth/login`、`/api/classroom/...`、`/api/kb/...`
- **THEN** 端点行为与重构前一致

### Requirement: Socket.io 保留

系统 SHALL 保留 `services/classroom_ws.py`，通过 `agentscope_socketio.py` 挂载到 `/socket.io` 路径，与 AgentScope Service 并行运行。

#### Scenario: 课堂实时通信

- **WHEN** 教师在课堂页切换课件页码
- **THEN** 通过 Socket.io 广播 `slide_change` 事件给所有学生
- **AND** 不经过 AgentScope Service（Socket.io 独立通道）

### Requirement: 前端基于 examples/web_ui 重构

系统 SHALL 删除 `frontend/src/`、`frontend/index.html`、`frontend/vite.config.ts`、`frontend/tsconfig*.json`、`frontend/package.json`，替换为 `examples/web_ui/frontend/` 的对应文件，并在此基础上扩展 HeBo 业务页面。

#### Scenario: 前端启动

- **WHEN** 运行 `pnpm dev`（在 `frontend/` 目录）
- **THEN** Vite 启动，监听 5173 端口
- **AND** 访问 `/` 重定向到 `/chat`
- **AND** 默认进入 SetupPage（首次配置 server_url）

#### Scenario: HeBo 业务页面新增

- **WHEN** 用户登录后
- **THEN** 可访问 `/login`、`/role-select`、`/admin/*`、`/teacher/*`、`/student/*`、`/common/knowledge`、`/common/settings` 等 HeBo 业务页面
- **AND** 这些页面与 examples 的 chat/credential/knowledge/schedule/setup 共存

#### Scenario: 现有前端组件复用

- **WHEN** 重构 HeBo 业务页面
- **THEN** 优先复用 examples 的 `components/ui/`（shadcn radix-nova）
- **AND** HeBo 特有组件（Monaco Editor、ECharts、Socket.io 客户端）作为新增依赖引入

### Requirement: 配置项扩展

系统 SHALL 在 `backend/app/config.py` 中新增 AgentScope 相关配置项：

- `AGENTSCOPE_MOUNT_PATH: str = ""`（空字符串表示不挂载子应用，AgentScope 端点直接在根 app 上注册）
- `AGENTSCOPE_WORKSPACE_DIR: str = "/tmp/hebo-agentscope-workspaces"`
- `AGENTSCOPE_LEADER_SYSTEM_PROMPT: str = "<默认中文 prompt>"`
- `AGENTSCOPE_WORKSPACE_TTL: float = 3600.0`
- `AGENTSCOPE_USE_REDIS_MESSAGE_BUS: bool = True`（True 用 RedisMessageBus，False 用 InMemoryMessageBus）
- `AGENTSCOPE_QDRANT_LOCATION: str = ":memory:"`（Qdrant 向量存储位置）

## MODIFIED Requirements

### Requirement: 后端依赖管理

`backend/pyproject.toml` 的 `[project.dependencies]` 新增 `agentscope[full]>=2.0.2`；`[project.optional-dependencies].phase2` 删除 `langchain>=0.3` 和 `langgraph>=0.2`，保留 `openai>=1.50` 和 `rq>=1.16`。

### Requirement: 前端依赖管理

`frontend/package.json` 基于 `examples/web_ui/frontend/package.json`，额外新增：
- `socket.io-client@^4.8`
- `@monaco-editor/react@^4.6`
- `echarts@^5.5`
- `zustand@^5.0`（可选，用于复杂状态）

### Requirement: 测试保留

现有 `backend/tests/` 全部保留。新增 `backend/tests/test_agentscope_{auth,templates,tools,routes,service}.py`。

## REMOVED Requirements

### Requirement: 现有应用入口

**Reason**：用户要求基于 examples 重建，现有 `backend/app/main.py` + `backend/app/api/` + `backend/app/agents/` 是手写实现，与 AgentScope Service 架构不兼容。

**Migration**：删除上述文件；业务逻辑通过 `agentscope_routes.py`（整合 9 个 API 路由）与 `agentscope_templates.py`（6 个 SubAgentTemplate）重新接入；现有 `models/`、`services/`、`workers/`、`schemas/`、`utils/` 作为库保留。

### Requirement: 现有前端入口

**Reason**：用户要求基于 `examples/web_ui` 重建前端，现有 `frontend/src/` 使用 React 18 + Vite 5 + 自定义 UI，与 examples 的 React 19 + Vite 8 + shadcn 不兼容。

**Migration**：删除 `frontend/src/`、`frontend/index.html`、`frontend/vite.config.ts`、`frontend/tsconfig*.json`、`frontend/package.json`；替换为 `examples/web_ui/frontend/` 的对应文件；HeBo 业务页面（admin/student/teacher/common/Login/RoleSelect）在新基座上重新实现，复用现有页面逻辑（`pages/teacher/Dashboard.tsx` 等）作为参考。

### Requirement: langchain/langgraph 可选依赖

**Reason**：`pyproject.toml` 的 `langchain>=0.3`、`langgraph>=0.2` 自添加以来从未被 import，是早期模板残留。

**Migration**：删除两行；保留 `openai>=1.50`（AgentScope 间接依赖）和 `rq>=1.16`（workers 在用）。
