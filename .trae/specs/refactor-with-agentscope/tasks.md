# Tasks

- [ ] Task 1: 依赖管理：在 `backend/pyproject.toml` 中移除 `langchain>=0.3` 和 `langgraph>=0.2`，新增 `agentscope>=2.0.2` 到 `dependencies`
  - [ ] SubTask 1.1: 编辑 `backend/pyproject.toml`，将 `agentscope>=2.0.2` 加入 `[project.dependencies]`
  - [ ] SubTask 1.2: 从 `[project.optional-dependencies].phase2` 删除 `langchain>=0.3` 和 `langgraph>=0.2` 两行
  - [ ] SubTask 1.3: 运行 `uv sync` 验证依赖可安装，无版本冲突
  - [ ] SubTask 1.4: 运行 `ruff check backend/app` 验证无 import 缺失

- [ ] Task 2: 新增 `backend/app/agents/agent_factory.py`：AgentScope Agent 工厂 + 百炼内置工具透传
  - [ ] SubTask 2.1: 实现 `BuiltinDashScopeTool(ToolBase)` 包装类，支持 `web_search`/`web_extractor`/`code_interpreter` 三种类型，`__call__` 抛 NotImplementedError（由 DashScope 服务端执行，不应被本地调用），`input_schema` 为空对象
  - [ ] SubTask 2.2: 实现 `_build_model()`：根据 `settings.LLM_PROVIDER` 返回 `DashScopeChatModel`（provider=qwen）或 `OpenAIChatModel`（provider=openai），credential 从 `settings.LLM_API_KEY` 注入，`model` 字段为 `settings.LLM_MODEL`，`stream=True`
  - [ ] SubTask 2.3: 实现 `_build_toolkit(extra_tools)`：构造 `Toolkit`，按 `settings.LLM_ENABLE_WEB_SEARCH`/`LLM_ENABLE_WEB_EXTRACTOR`/`LLM_ENABLE_CODE_INTERPRETER` 开关添加 `BuiltinDashScopeTool` 实例，再合并 `extra_tools`
  - [ ] SubTask 2.4: 实现 `build_agent(name, system_prompt, tools=None) -> Agent | None`：当 `settings.LLM_API_KEY` 为空或 `LLM_PROVIDER=mock` 时返回 `None`；否则返回 `Agent(name=..., system_prompt=..., model=_build_model(), toolkit=_build_toolkit(tools))`
  - [ ] SubTask 2.5: 单元测试 `tests/test_agent_factory.py`：mock 模式返回 None；qwen 模式返回带 DashScopeChatModel 的 Agent；toolkit 工具开关按配置增减

- [ ] Task 3: 改造 `services/llm_client.py`：内部转调 AgentScope，对外 API 不变
  - [ ] SubTask 3.1: `responses_create(input_text, system, tools)` 内部改为构造 `DashScopeChatModel` + `UserMsg` + `SystemMsg`，调用 `await model(messages, tools=...)`，从返回的 `ChatResponse` 提取 `output_text` 和 `tool_calls`，组装成现有返回 dict 结构 `{"output_text": str, "raw": dict, "tool_calls": list}`
  - [ ] SubTask 3.2: `responses_create_stream(input_text, system, tools)` 内部改为 `async for chunk in await model(messages, tools=...)`，从 `chunk.content` 的 `TextBlock` 增量提取文本 yield
  - [ ] SubTask 3.3: 保留 `_is_configured()` / `get_builtin_tools()` / `make_function_tool()` 不变
  - [ ] SubTask 3.4: 处理百炼内置工具透传：将 `get_builtin_tools()` 返回的 list[dict] 转为 `BuiltinDashScopeTool` 实例列表，与 `tools` 参数合并后传给 `Agent.toolkit`
  - [ ] SubTask 3.5: 验证 `tests/test_llm_client.py`（如存在）或现有调用方测试全部通过

- [ ] Task 4: 改造 `agents/qa_graph.py`：用 AgentScope 替换 `_openai_chat` / `_openai_chat_stream`
  - [ ] SubTask 4.1: `run_stream`：先 RAG 检索 citations，再 `agent = build_agent("qa_assistant", QA_SYSTEM_PROMPT)`；若 agent 为 None 走现有 mock；否则 `async for event in agent.reply_stream(UserMsg("user", message))`，将 `TextBlockDeltaEvent` 转为 `{"type":"delta","content":"..."}` yield，保留 `start`/`citations`/`end` 事件结构
  - [ ] SubTask 4.2: `run`（非流式）：先 RAG 检索 citations，再 `agent = build_agent(...)`；若 None 走 mock；否则 `result = await agent.reply(UserMsg(...))`，从 `result.get_text_content()` 取文本，组装 `{"content": str, "citations": list[dict]}` 返回
  - [ ] SubTask 4.3: 删除 `_openai_chat` / `_openai_chat_stream` 函数（已被 AgentScope 调用取代）
  - [ ] SubTask 4.4: 删除 `import httpx` / `from app.services.llm import get_provider`（如不再使用）
  - [ ] SubTask 4.5: 验证 `tests/test_qa_graph.py` 或 `tests/test_chat.py` 全部通过（含 mock 模式和 LLM 配置但调用失败的降级路径）

- [ ] Task 5: 改造 `agents/lecture_graph.py`：用 AgentScope 替换 `_openai_generate_lecture`
  - [ ] SubTask 5.1: `run`：检索素材后 `agent = build_agent("lecture_writer", LECTURE_SYSTEM_PROMPT)`；若 None 走 `_build_mock_lecture`；否则 `result = await agent.reply(UserMsg("user", prompt))`，从 `result.get_text_content()` 取 markdown，写入 Lecture 表
  - [ ] SubTask 5.2: 删除 `_openai_generate_lecture` 函数和 `import httpx`
  - [ ] SubTask 5.3: 验证 `tests/test_lecture_graph.py` 或相关测试通过

- [ ] Task 6: 改造 `agents/exercise_graph.py`：用 AgentScope 替换 `_openai_generate_exercises`
  - [ ] SubTask 6.1: `run`：`agent = build_agent("exercise_writer", EXERCISE_SYSTEM_PROMPT)`；若 None 走 `_mock_exercises`；否则 `result = await agent.reply(UserMsg("user", prompt))`，从文本中解析 JSON 数组（保留现有 ```json 围栏剥离逻辑），去重后入库
  - [ ] SubTask 6.2: 删除 `_openai_generate_exercises` 函数和 `import httpx`
  - [ ] SubTask 6.3: 验证 `tests/test_exercise_graph.py` 或相关测试通过

- [ ] Task 7: 改造 `agents/lab_graph.py`：用 AgentScope 替换 LLM 调用
  - [ ] SubTask 7.1: 读取现有 `lab_graph.py` 确认 LLM 调用结构（prompt + JSON 解析）
  - [ ] SubTask 7.2: `run`：`agent = build_agent("lab_designer", LAB_SYSTEM_PROMPT)`；若 None 走 `_build_mock_lab`；否则 `result = await agent.reply(UserMsg(...))`，解析 JSON 入库
  - [ ] SubTask 7.3: 删除原有 httpx 直调代码
  - [ ] SubTask 7.4: 验证 `tests/test_lab_graph.py` 或相关测试通过

- [ ] Task 8: 改造 `agents/assessment_graph.py`：用 AgentScope 替换 LLM 调用
  - [ ] SubTask 8.1: 读取现有 `assessment_graph.py` 确认 LLM 调用结构
  - [ ] SubTask 8.2: `run`：`agent = build_agent("assessor", ASSESS_SYSTEM_PROMPT)`；若 None 走 `_build_mock_suggestions`；否则 `result = await agent.reply(UserMsg(...))`，解析建议数组
  - [ ] SubTask 8.3: 删除原有 httpx 直调代码
  - [ ] SubTask 8.4: 验证 `tests/test_assessment_graph.py` 或相关测试通过

- [ ] Task 9: 改造 `agents/guide_graph.py`：用 AgentScope 替换 LLM 调用
  - [ ] SubTask 9.1: 读取现有 `guide_graph.py` 确认 LLM 调用结构
  - [ ] SubTask 9.2: `run`：`agent = build_agent("guide", GUIDE_SYSTEM_PROMPT)`；若 None 走 `_build_mock_nodes`；否则 `result = await agent.reply(UserMsg(...))`，解析学习路径节点
  - [ ] SubTask 9.3: 删除原有 httpx 直调代码
  - [ ] SubTask 9.4: 验证 `tests/test_guide_graph.py` 或相关测试通过

- [ ] Task 10: 全量回归验证
  - [ ] SubTask 10.1: `bun run lint:backend`（ruff check + format）通过
  - [ ] SubTask 10.2: `bun run test:backend`（pytest）全部通过，数量不少于 75
  - [ ] SubTask 10.3: 验证 `api/chat.py`、`api/students.py`、`workers/generation.py` 三个调用方文件未修改且仍能正确 import
  - [ ] SubTask 10.4: 手动验证 mock 模式（`LLM_PROVIDER=mock`）下 6 个 agent 全部走 mock 分支，无 AgentScope 调用
  - [ ] SubTask 10.5: 手动验证配置了 `LLM_PROVIDER=qwen` + `LLM_API_KEY` 时，`build_agent` 返回非 None 的 Agent 实例（不实际调用 LLM，仅验证构造）

# Task Dependencies

- Task 1（依赖管理）→ 必须先完成，所有后续 Task 依赖 agentscope 已安装
- Task 2（agent_factory）→ Task 3/4/5/6/7/8/9 均依赖此模块
- Task 3（llm_client 改造）可与 Task 4-9 并行，但建议先做以验证 AgentScope 模型调用模式
- Task 4-9（6 个 agent 改造）相互独立，可并行
- Task 10（回归验证）→ 依赖 Task 1-9 全部完成
