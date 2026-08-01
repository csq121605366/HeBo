# 基于 AgentScope 2.0 重构智能体 Spec

## Why

当前 6 个智能体（qa/lecture/exercise/lab/assessment/guide）均为手写 async 函数 + httpx 直调百炼 HTTP，缺少统一抽象：每个 agent 重复实现 LLM 调用分流、失败降级、工具注册、流式 SSE 解析、上下文拼接等逻辑。引入 AgentScope 2.0 可获得：统一的 `Agent` 抽象、原生 async + 流式事件、`Toolkit` 工具容器、`DashScopeChatModel` 一等公民支持、权限/中间件扩展点。同时移除 `pyproject.toml` 中从未被 import 的 `langchain`/`langgraph` 残留依赖。

## What Changes

- **新增依赖**：`agentscope>=2.0.2`（Apache-2.0，Python ≥3.11，本项目 3.12 满足）
- **移除依赖**：`pyproject.toml` 中 `[project.optional-dependencies].phase2` 的 `langchain>=0.3`、`langgraph>=0.2`（全仓库 0 处 import，遗留项）
- **新增模块**：`backend/app/agents/agent_factory.py`——集中构造 `DashScopeChatModel` + `Toolkit`，按 `settings.LLM_API_KEY` 切换 mock/真实模式
- **改造 6 个 agent**：内部改用 `Agent.reply()` / `Agent.reply_stream()`，但**对外函数签名保持不变**（`run(db, ...) -> dict|str|list[str]`、`run_stream(db, ...) -> AsyncGenerator[dict, None]`），调用方（`api/chat.py`、`api/students.py`、`workers/generation.py`）零改动
- **保留 mock 降级**：`LLM_API_KEY` 为空或 `LLM_PROVIDER=mock` 时仍走现有 mock 实现，CI 友好
- **保留百炼 Responses API 4 个内置工具**：`web_search`/`web_extractor`/`code_interpreter` 通过自定义 `BuiltinTool` 包装类透传给 DashScope，`function` 走 AgentScope 原生 `FunctionTool`
- **改造 `services/llm_client.py`**：内部转调 AgentScope `DashScopeChatModel`，对外 API（`responses_create`/`responses_create_stream`/`get_builtin_tools`/`make_function_tool`）保持不变，避免连锁修改
- **不引入 Agent Service**：本次只用库层 `Agent`，不引入 `create_app`/Redis MessageBus/Workspace（避免引入新基础设施）。Agent Service 留待后续按需引入
- **不引入 Workspace/沙箱**：现有 Judge0 subprocess 判题保持不变
- **不引入长期记忆**：现有 RAG（pg_sorted_heap 图索引 + pgvector）保持不变
- **BREAKING**（仅内部）：`agents/__init__.py` 的导出符号不变，但实现文件内部结构变化；`services/llm.py` 的 `extract_entities`/`embed_texts` 不受影响（继续走 OpenAI 兼容 `/chat/completions` + `/embeddings`，不切换到 AgentScope 模型层，因为 AgentScope 的 embedding 不在调研范围内）

## Impact

- **Affected specs**：无对外契约变更；`complete-remaining-phases` spec 中的 agent 实现细节被替换，但 API 行为不变
- **Affected code**：
  - `backend/pyproject.toml`（依赖增删）
  - `backend/app/agents/agent_factory.py`（新增）
  - `backend/app/agents/qa_graph.py`（改造 run / run_stream 内部实现）
  - `backend/app/agents/lecture_graph.py`（同上）
  - `backend/app/agents/exercise_graph.py`（同上）
  - `backend/app/agents/lab_graph.py`（同上）
  - `backend/app/agents/assessment_graph.py`（同上）
  - `backend/app/agents/guide_graph.py`（同上）
  - `backend/app/agents/__init__.py`（导出不变）
  - `backend/app/services/llm_client.py`（内部转调 AgentScope，对外 API 不变）
  - `.env.example`（无新增配置，AgentScope 读 `DASHSCOPE_API_KEY` 环境变量，复用现有 `LLM_API_KEY` 注入）
- **调用方零改动**：`api/chat.py`、`api/students.py`、`workers/generation.py` 不需要修改
- **测试**：现有 75 个后端测试必须全部通过；新增针对 `agent_factory` 的单元测试

## ADDED Requirements

### Requirement: AgentScope Agent 工厂

系统 SHALL 在 `backend/app/agents/agent_factory.py` 中提供 `build_agent(name, system_prompt, tools=None)` 工厂函数，返回配置好的 `agentscope.agent.Agent` 实例。

#### Scenario: LLM 已配置

- **WHEN** `settings.LLM_API_KEY` 非空且 `settings.LLM_PROVIDER` ∈ {`qwen`, `openai`}
- **THEN** 返回的 `Agent` 内部 `model` 为 `DashScopeChatModel`（provider=qwen）或 `OpenAIChatModel`（provider=openai），`credential` 注入对应 API Key，`model` 字段为 `settings.LLM_MODEL`
- **AND** `Agent.toolkit` 包含百炼内置工具（`web_search`/`web_extractor`/`code_interpreter`，按 `settings.LLM_ENABLE_*` 开关）+ 调用方传入的 `tools`

#### Scenario: LLM 未配置（mock 模式）

- **WHEN** `settings.LLM_API_KEY` 为空或 `settings.LLM_PROVIDER=mock`
- **THEN** `build_agent` 返回 `None`，调用方据此走 mock 路径

### Requirement: 百炼内置工具透传

系统 SHALL 提供 `BuiltinDashScopeTool` 包装类（继承 `agentscope.tool.ToolBase`），将百炼 Responses API 的服务端内置工具（`web_search`/`web_extractor`/`code_interpreter`）以特殊 tool 类型透传给 `DashScopeChatModel`，不本地执行，由 DashScope 服务端处理后注入模型上下文。

#### Scenario: 联网搜索开启

- **WHEN** `settings.LLM_ENABLE_WEB_SEARCH=True`
- **THEN** `Agent.toolkit` 包含一个 `type=web_search` 的 `BuiltinDashScopeTool`，在构造 DashScope API 请求时透传该工具

#### Scenario: 代码解释器关闭

- **WHEN** `settings.LLM_ENABLE_CODE_INTERPRETER=False`
- **THEN** `Agent.toolkit` 不包含 `code_interpreter` 工具

### Requirement: 流式问答事件转 SSE

系统 SHALL 在 `qa_graph.run_stream` 中将 `agent.reply_stream()` 产出的 `AgentEvent` 转换为现有 SSE 事件格式（`{"type":"start"}` / `{"type":"delta","content":"..."}` / `{"type":"citations","items":[...]}` / `{"type":"end"}`），保持前端订阅协议不变。

#### Scenario: 流式输出

- **WHEN** 前端调用 `/api/chat/stream` 端点
- **THEN** 后端通过 `agent.reply_stream()` 获取 `TextBlockDeltaEvent`，逐 token 包装为 `{"type":"delta","content":"..."}` 事件 yield
- **AND** 引用列表（`citations` 事件）在流式开始前由 RAG 检索预先获取，与 LLM 流式并行

### Requirement: 对外函数签名不变

系统 SHALL 保持以下函数签名不变，确保调用方零改动：

- `qa_graph.run(db, user_id, role, course_id, message) -> {"content": str, "citations": list[dict]}`
- `qa_graph.run_stream(db, user_id, role, course_id, message) -> AsyncGenerator[dict, None]`
- `lecture_graph.run(db, course_id, owner_id, params) -> str`（返回 Lecture.id）
- `exercise_graph.run(db, course_id, owner_id, params) -> list[str]`（返回 Exercise.id 列表）
- `lab_graph.run(db, course_id, owner_id, params) -> str`（返回 LabTask.id）
- `assessment_graph.run(db, class_id, owner_id) -> dict`（返回学情报告）
- `guide_graph.run(db, student_id, course_id) -> LearningPath`

#### Scenario: 现有调用方无改动

- **WHEN** 重构完成后运行 `api/chat.py`、`api/students.py`、`workers/generation.py`
- **THEN** 所有调用点无需修改 import 和函数调用

## MODIFIED Requirements

### Requirement: Agent 实现方式

6 个 agent 函数的**签名与返回值不变**，但内部实现从「手写 httpx + 手工 SSE 解析」改为「构造 `Agent` + 调用 `reply()`/`reply_stream()`」。每个 agent 保留 mock 降级分支：`build_agent` 返回 `None` 时走现有 mock 实现（`_build_mock_reply`/`_build_mock_lecture`/`_mock_exercises`/`_mock_template`/`_build_mock_suggestions`/`_build_mock_nodes`）。

### Requirement: llm_client 转调 AgentScope

`services/llm_client.py` 的 `responses_create` / `responses_create_stream` 内部实现改为构造 `DashScopeChatModel` + `Msg` 并调用 `model(messages)`，但对外 API（函数签名、返回 dict 结构）保持不变。`get_builtin_tools` / `make_function_tool` 保持不变。

## REMOVED Requirements

### Requirement: langchain/langgraph 可选依赖

**Reason**：`pyproject.toml` 的 `[project.optional-dependencies].phase2` 中 `langchain>=0.3`、`langgraph>=0.2` 自添加以来从未被任何代码 import（全仓库 `import langgraph` / `from langgraph` / `import langchain` / `from langchain` 均 0 处匹配），是早期模板残留。引入 AgentScope 后这些依赖更加冗余。

**Migration**：删除 `pyproject.toml` 中 `langchain>=0.3` 和 `langgraph>=0.2` 两行；保留 `openai>=1.50`（AgentScope 的 DashScope provider 可能间接依赖）和 `rq>=1.16`（workers 在用）。已安装这些包的环境无需卸载，仅停止声明。
