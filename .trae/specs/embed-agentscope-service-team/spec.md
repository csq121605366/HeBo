# 嵌入 AgentScope 服务与团队 Spec

## Why

现有 6 个 agent（qa/lecture/exercise/lab/assessment/guide）为手写 async 函数 + httpx 直调，缺少统一的服务化能力：会话状态持久化、SSE 流式回放、多订阅者扇出、Cron 调度、后台任务卸载、多智能体协作。引入 AgentScope 2.0.2 的 `agent-service`（多租户 FastAPI 服务）与 `agent-team`（Leader-Worker 协作）层，将现有 6 个 agent 注册为 Worker 模板，由 Leader 智能体统一编排，可获得开箱即用的会话管理、团队协作、调度能力，同时保留现有 `/api/*` 接口作为兼容入口（前端零改动）。

## What Changes

- **新增依赖**：`agentscope[full]>=2.0.2` 加入 `backend/pyproject.toml` 的 `[project.dependencies]`（Apache-2.0，Python ≥3.11，本项目 3.12 满足）
- **移除依赖**：`pyproject.toml` 中 `[project.optional-dependencies].phase2` 的 `langchain>=0.3`、`langgraph>=0.2`（全仓库 0 处 import，遗留项）
- **新增模块 `backend/app/agentscope_service.py`**：构造 AgentScope FastAPI 子应用，复用现有 Redis 实例（`RedisStorage` + `RedisMessageBus` 指向 `settings.REDIS_URL`），使用 `LocalWorkspaceManager` 隔离工作区
- **新增模块 `backend/app/agentscope_auth.py`**：JWT 鉴权中间件，从现有 JWT 解析 `user_id` 注入 `X-User-ID` header，对接 AgentScope Service 的鉴权占位
- **新增模块 `backend/app/agentscope_templates.py`**：注册 6 个 `SubAgentTemplate`（`qa`/`lecture`/`exercise`/`lab`/`assessment`/`guide`），每个 template 配置专属 `system_prompt_template`（复用现有 agent 的 prompt 逻辑）、`permission_context`、`react_config`
- **改造 `backend/app/main.py`**：在现有 FastAPI 应用上 `app.mount("/agentscope", agentscope_app)`，挂载 AgentScope 子应用
- **保留现有 `/api/*` 接口**：`api/chat.py`、`api/students.py`、`workers/generation.py` 不修改，前端现有调用零改动
- **新增端点 `/agentscope/chat` + `/agentscope/sessions/{id}/stream`**：作为新的智能体服务入口，前端可渐进式迁移
- **Leader 智能体**：默认注册一个 leader agent（名为 `hebo-leader`），其 system_prompt 引导它根据用户请求类型（问答/讲义/出题/实验/学情/学习路径）使用 `TeamCreate` + `AgentCreate(subagent_type=...)` 派生对应 worker，通过 `TeamSay` 收集结果后汇总返回
- **Worker 继承模型**：所有 worker 继承 leader 的 `DashScopeChatModel`（`qwen3.7-plus`）+ 工作区上下文
- **百炼内置工具透传**：`web_search`/`web_extractor`/`code_interpreter` 通过 `extra_agent_tools` 工厂注入到每个 agent 的 toolkit
- **不替换现有数据库**：现有 PostgreSQL（业务数据）+ Redis（缓存）保持不变；AgentScope Service 用同一个 Redis 实例的不同 key 命名空间（`agentscope:*`）避免冲突
- **BREAKING**（仅内部）：`pyproject.toml` 删除 langchain/langgraph；现有 `services/llm_client.py` 与 6 个 agent 的 async 函数保持不变（作为兼容后端继续被 `/api/*` 调用），新增 AgentScope 路径作为并行实现

## Impact

- **Affected specs**：`complete-remaining-phases`（agent 实现保持兼容）；`refactor-with-agentscope`（被本 spec 取代，不执行）
- **Affected code**：
  - `backend/pyproject.toml`（依赖增删）
  - `backend/app/main.py`（挂载 AgentScope 子应用）
  - `backend/app/agentscope_service.py`（新增）
  - `backend/app/agentscope_auth.py`（新增）
  - `backend/app/agentscope_templates.py`（新增）
  - `backend/app/config.py`（新增 AgentScope 相关配置项）
  - `.env.example`（新增 `AGENTSCOPE_MOUNT_PATH`、`AGENTSCOPE_WORKSPACE_DIR`、`AGENTSCOPE_LEADER_SYSTEM_PROMPT`）
- **调用方零改动**：`api/chat.py`、`api/students.py`、`workers/generation.py` 不修改
- **基础设施**：复用现有 Redis（无新增服务）；现有 PostgreSQL 不变
- **测试**：现有 75 个后端测试全部通过；新增针对 AgentScope 服务挂载、JWT 中间件、template 注册的单元测试

## ADDED Requirements

### Requirement: AgentScope 子应用挂载

系统 SHALL 在 `backend/app/agentscope_service.py` 中提供 `build_agentscope_app()` 函数，返回配置好的 AgentScope FastAPI 应用实例，并在 `main.py` 中通过 `app.mount(settings.AGENTSCOPE_MOUNT_PATH, agentscope_app)` 挂载到主应用。

#### Scenario: 服务启动

- **WHEN** 后端 FastAPI 应用启动
- **THEN** AgentScope 子应用挂载到 `/agentscope` 路径（默认）
- **AND** `RedisStorage` 与 `RedisMessageBus` 连接到 `settings.REDIS_URL` 指向的 Redis 实例
- **AND** `LocalWorkspaceManager` 使用 `settings.AGENTSCOPE_WORKSPACE_DIR` 作为工作区根目录
- **AND** 启动后访问 `GET /agentscope/docs` 可见 AgentScope OpenAPI 文档

#### Scenario: Redis 复用

- **WHEN** 现有 Redis 已被 Socket.io / 缓存等模块使用
- **THEN** AgentScope 的 `RedisStorage` 与 `RedisMessageBus` 使用同一 Redis 实例
- **AND** AgentScope 的 key 命名空间与现有 Redis 使用方不冲突（由 AgentScope 内部管理）

### Requirement: JWT 鉴权对接

系统 SHALL 在 `backend/app/agentscope_auth.py` 中提供 `JWTAuthMiddleware`（ASGI 中间件），从请求的 `Authorization: Bearer <token>` header 解析现有 JWT，提取 `sub`（user_id），注入到 `X-User-ID` header 后传递给 AgentScope Service。

#### Scenario: 已登录用户访问

- **WHEN** 客户端携带有效 JWT 访问 `/agentscope/chat`
- **THEN** 中间件解析 JWT，提取 user_id，注入 `X-User-ID` header
- **AND** AgentScope Service 将该请求归属于此 user_id 的租户

#### Scenario: 未认证访问

- **WHEN** 客户端未携带 JWT 或 JWT 无效
- **THEN** 中间件返回 401 Unauthorized
- **AND** 不进入 AgentScope Service 路由

### Requirement: 6 个 Worker 模板注册

系统 SHALL 在 `backend/app/agentscope_templates.py` 中注册 6 个 `SubAgentTemplate`，分别对应现有 6 个 agent 的能力边界。

#### Scenario: 模板类型枚举

- **WHEN** Leader 调用 `AgentCreate` 工具
- **THEN** 工具 schema 的 `subagent_type` 参数枚举包含：`qa`、`lecture`、`exercise`、`lab`、`assessment`、`guide`、`default`

#### Scenario: qa 模板

- **WHEN** Leader 派生 `subagent_type=qa` 的 worker
- **THEN** Worker 的 system_prompt 引导其作为高校编程课程答疑助手，使用苏格拉底式引导，基于双库 RAG（课程素材 + 个人知识库）回答
- **AND** Worker 的 `react_config.max_iterations=10`

#### Scenario: assessment 模板

- **WHEN** Leader 派生 `subagent_type=assessment` 的 worker
- **THEN** Worker 的 system_prompt 引导其生成学情分析与干预建议
- **AND** Worker 的 `permission_context` 为只读（`PermissionMode.EXPLORE`）

### Requirement: Leader 智能体

系统 SHALL 注册一个默认 Leader 智能体（名为 `hebo-leader`），其 system_prompt 引导它根据用户请求类型派生对应 worker。

#### Scenario: 用户提问

- **WHEN** 用户通过 `POST /agentscope/chat` 发送「请讲解 BST 删除操作」
- **THEN** Leader 调用 `TeamCreate` 创建团队
- **AND** Leader 调用 `AgentCreate(subagent_type="qa", ...)` 派生 qa worker
- **AND** Worker 完成后通过 `TeamSay` 回报结果
- **AND** Leader 汇总结果返回用户

#### Scenario: 直接回答

- **WHEN** 用户发送简单问候（如「你好」）
- **THEN** Leader 可选择不派生 worker，直接回复

### Requirement: 百炼内置工具透传

系统 SHALL 通过 `create_app(extra_agent_tools=...)` 工厂，为每个 agent 注入百炼 Responses API 的服务端内置工具（`web_search`/`web_extractor`/`code_interpreter`），按 `settings.LLM_ENABLE_*` 开关控制。

#### Scenario: 联网搜索开启

- **WHEN** `settings.LLM_ENABLE_WEB_SEARCH=True`
- **THEN** 每个 agent 的 toolkit 包含 `web_search` 工具

#### Scenario: 代码解释器关闭

- **WHEN** `settings.LLM_ENABLE_CODE_INTERPRETER=False`
- **THEN** 每个 agent 的 toolkit 不包含 `code_interpreter`

### Requirement: 配置项

系统 SHALL 在 `backend/app/config.py` 中新增以下配置项，默认值在 `.env.example` 中同步：

- `AGENTSCOPE_MOUNT_PATH: str = "/agentscope"`——子应用挂载路径
- `AGENTSCOPE_WORKSPACE_DIR: str = "/tmp/hebo-agentscope-workspaces"`——工作区根目录
- `AGENTSCOPE_LEADER_SYSTEM_PROMPT: str = "<默认中文 prompt>"`——Leader 系统提示词
- `AGENTSCOPE_WORKSPACE_TTL: float = 3600.0`——空闲工作区淘汰秒数

## MODIFIED Requirements

### Requirement: 主应用入口

`backend/app/main.py` 在现有 FastAPI 应用基础上挂载 AgentScope 子应用。挂载逻辑在 `lifespan` 之外执行（AgentScope 子应用自带 lifespan 管理 Redis 连接池）。现有路由（`/api/*`、`/health`、`/socket.io`）不变。

### Requirement: 依赖管理

`backend/pyproject.toml` 的 `[project.dependencies]` 新增 `agentscope[full]>=2.0.2`；`[project.optional-dependencies].phase2` 删除 `langchain>=0.3` 和 `langgraph>=0.2`（保留 `openai>=1.50` 和 `rq>=1.16`）。

## REMOVED Requirements

### Requirement: langchain/langgraph 可选依赖

**Reason**：`pyproject.toml` 的 `[project.optional-dependencies].phase2` 中 `langchain>=0.3`、`langgraph>=0.2` 自添加以来从未被任何代码 import，是早期模板残留。引入 AgentScope 后这些依赖更加冗余。

**Migration**：删除两行；保留 `openai>=1.50`（AgentScope DashScope provider 间接依赖）和 `rq>=1.16`（workers 在用）。已安装这些包的环境无需卸载，仅停止声明。
