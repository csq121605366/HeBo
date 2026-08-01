# Checklist

## 依赖管理

- [ ] `backend/pyproject.toml` 的 `[project.dependencies]` 包含 `agentscope>=2.0.2`
- [ ] `backend/pyproject.toml` 的 `[project.optional-dependencies].phase2` 不再包含 `langchain>=0.3`
- [ ] `backend/pyproject.toml` 的 `[project.optional-dependencies].phase2` 不再包含 `langgraph>=0.2`
- [ ] `uv sync` 成功，无版本冲突
- [ ] 全仓库无 `import langchain` / `from langchain` / `import langgraph` / `from langgraph` 残留

## agent_factory 模块

- [ ] `backend/app/agents/agent_factory.py` 文件存在
- [ ] `BuiltinDashScopeTool` 类继承 `agentscope.tool.ToolBase`
- [ ] `BuiltinDashScopeTool` 支持 `web_search` / `web_extractor` / `code_interpreter` 三种类型
- [ ] `BuiltinDashScopeTool.__call__` 抛 `NotImplementedError`（由 DashScope 服务端执行）
- [ ] `build_agent(name, system_prompt, tools=None)` 函数存在
- [ ] `LLM_PROVIDER=mock` 或 `LLM_API_KEY` 为空时，`build_agent` 返回 `None`
- [ ] `LLM_PROVIDER=qwen` 且 `LLM_API_KEY` 非空时，`build_agent` 返回 `Agent` 实例
- [ ] 返回的 `Agent` 实例 `model` 为 `DashScopeChatModel`，`model.model` 字段为 `settings.LLM_MODEL`
- [ ] `LLM_ENABLE_WEB_SEARCH=True` 时 toolkit 包含 web_search 工具
- [ ] `LLM_ENABLE_CODE_INTERPRETER=False` 时 toolkit 不包含 code_interpreter 工具
- [ ] `tests/test_agent_factory.py` 测试通过

## llm_client 改造

- [ ] `services/llm_client.py` 的 `responses_create` 函数签名不变
- [ ] `services/llm_client.py` 的 `responses_create_stream` 函数签名不变
- [ ] `responses_create` 返回 dict 仍包含 `output_text` / `raw` / `tool_calls` 三个键
- [ ] `responses_create_stream` 仍为 `AsyncGenerator[str, None]`，逐 token yield 文本
- [ ] `get_builtin_tools()` / `make_function_tool()` 函数不变
- [ ] `_is_configured()` 行为不变

## 6 个 agent 改造

- [ ] `qa_graph.run(db, user_id, role, course_id, message)` 签名不变，返回 `{"content": str, "citations": list[dict]}`
- [ ] `qa_graph.run_stream(db, user_id, role, course_id, message)` 签名不变，yield `{"type":"start"|"delta"|"citations"|"end", ...}`
- [ ] `qa_graph` 中 `_openai_chat` / `_openai_chat_stream` 函数已删除
- [ ] `lecture_graph.run(db, course_id, owner_id, params)` 签名不变，返回 Lecture.id
- [ ] `lecture_graph` 中 `_openai_generate_lecture` 函数已删除
- [ ] `exercise_graph.run(db, course_id, owner_id, params)` 签名不变，返回 Exercise.id 列表
- [ ] `exercise_graph` 中 `_openai_generate_exercises` 函数已删除
- [ ] `lab_graph.run(db, course_id, owner_id, params)` 签名不变，返回 LabTask.id
- [ ] `lab_graph` 中原有 httpx 直调代码已删除
- [ ] `assessment_graph.run(db, class_id, owner_id)` 签名不变，返回学情报告 dict
- [ ] `assessment_graph` 中原有 httpx 直调代码已删除
- [ ] `guide_graph.run(db, student_id, course_id)` 签名不变，返回 LearningPath
- [ ] `guide_graph` 中原有 httpx 直调代码已删除
- [ ] 每个 agent 保留 mock 降级分支（`build_agent` 返回 None 时走 mock）

## 调用方零改动

- [ ] `backend/app/api/chat.py` 未被修改
- [ ] `backend/app/api/students.py` 未被修改
- [ ] `backend/app/workers/generation.py` 未被修改
- [ ] `backend/app/agents/__init__.py` 导出符号不变（`run_qa` / `run_qa_stream` / `run_lecture` / `run_exercise` / `run_lab` / `run_assessment` / `run_guide`）

## 回归验证

- [ ] `bun run lint:backend` 通过（ruff check + format）
- [ ] `bun run test:backend` 全部通过
- [ ] 后端测试数量不少于 75
- [ ] mock 模式下 6 个 agent 全部走 mock 分支（无 AgentScope HTTP 调用）
- [ ] 配置 `LLM_PROVIDER=qwen` + `LLM_API_KEY` 时 `build_agent` 返回非 None（仅验证构造，不实际调用 LLM）
