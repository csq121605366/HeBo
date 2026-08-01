# Checklist

## 依赖管理

- [ ] `backend/pyproject.toml` 的 `[project.dependencies]` 包含 `agentscope[full]>=2.0.2`
- [ ] `backend/pyproject.toml` 的 `[project.optional-dependencies].phase2` 不再包含 `langchain>=0.3`
- [ ] `backend/pyproject.toml` 的 `[project.optional-dependencies].phase2` 不再包含 `langgraph>=0.2`
- [ ] `uv sync` 成功，无版本冲突
- [ ] 全仓库无 `import langchain` / `from langchain` / `import langgraph` / `from langgraph` 残留

## 配置项

- [ ] `backend/app/config.py` 包含 `AGENTSCOPE_MOUNT_PATH` 配置项，默认 `/agentscope`
- [ ] `backend/app/config.py` 包含 `AGENTSCOPE_WORKSPACE_DIR` 配置项
- [ ] `backend/app/config.py` 包含 `AGENTSCOPE_LEADER_SYSTEM_PROMPT` 配置项
- [ ] `backend/app/config.py` 包含 `AGENTSCOPE_WORKSPACE_TTL` 配置项，默认 3600.0
- [ ] `.env.example` 同步新增所有 AgentScope 配置项

## JWT 鉴权中间件

- [ ] `backend/app/agentscope_auth.py` 文件存在
- [ ] `JWTAuthMiddleware` 类实现 ASGI 中间件接口
- [ ] 携带有效 JWT 时，user_id 注入 `X-User-ID` header
- [ ] 未携带 JWT 时返回 401
- [ ] JWT 无效时返回 401
- [ ] 非 `/agentscope` 路径请求透传
- [ ] `tests/test_agentscope_auth.py` 测试通过

## Worker 模板注册

- [ ] `backend/app/agentscope_templates.py` 文件存在
- [ ] `build_sub_agent_templates()` 返回 6 个 `SubAgentTemplate`
- [ ] 6 个 template 的 type 分别为：`qa`、`lecture`、`exercise`、`lab`、`assessment`、`guide`
- [ ] 每个 template 的 `system_prompt_template` 包含 `{team_name}`、`{team_description}`、`{member_name}`、`{member_description}`、`{leader_name}` 占位符
- [ ] `assessment` template 的 `permission_context` 使用 `PermissionMode.EXPLORE`
- [ ] `tests/test_agentscope_templates.py` 测试通过

## AgentScope 服务构造

- [ ] `backend/app/agentscope_service.py` 文件存在
- [ ] `build_agentscope_app()` 返回 FastAPI 实例
- [ ] 使用 `RedisStorage` 连接现有 Redis
- [ ] 使用 `RedisMessageBus` 连接现有 Redis
- [ ] 使用 `LocalWorkspaceManager` 指向 `settings.AGENTSCOPE_WORKSPACE_DIR`
- [ ] `extra_middlewares` 包含 `JWTAuthMiddleware`
- [ ] `sub_agent_templates` 包含 6 个 template
- [ ] `extra_agent_tools` 工厂根据 `LLM_ENABLE_*` 返回百炼内置工具
- [ ] `BuiltinDashScopeTool` 类继承 `ToolBase`，`__call__` 抛 NotImplementedError
- [ ] `tests/test_agentscope_service.py` 测试通过

## 主应用挂载

- [ ] `backend/app/main.py` import `build_agentscope_app`
- [ ] `backend/app/main.py` 调用 `app.mount(settings.AGENTSCOPE_MOUNT_PATH, build_agentscope_app())`
- [ ] 现有路由 `/api/*` 不受影响
- [ ] 现有路由 `/health` 不受影响
- [ ] 现有路由 `/socket.io` 不受影响
- [ ] `GET /agentscope/docs` 返回 AgentScope OpenAPI 文档

## Leader 智能体注册

- [ ] `register_default_leader(storage)` 函数存在
- [ ] 启动后 `hebo-leader` 智能体存在于 storage
- [ ] 重复注册幂等（不报错）
- [ ] Leader system_prompt 引导其使用 `TeamCreate` + `AgentCreate` + `TeamSay`
- [ ] `tests/test_agentscope_leader.py` 测试通过

## 兼容性

- [ ] `backend/app/api/chat.py` 未被修改
- [ ] `backend/app/api/students.py` 未被修改
- [ ] `backend/app/workers/generation.py` 未被修改
- [ ] 现有 6 个 agent 文件（`agents/qa_graph.py` 等）未被修改
- [ ] `services/llm_client.py` 未被修改

## 回归验证

- [ ] `bun run lint:backend` 通过（ruff check + format）
- [ ] `bun run test:backend` 全部通过
- [ ] 后端测试数量不少于 75
- [ ] 启动后端服务，`GET /agentscope/docs` 返回 200
- [ ] `GET /agentscope/credential/schemas` 返回 200
- [ ] 未携带 JWT 访问 `/agentscope/chat` 返回 401
- [ ] 携带有效 JWT 访问 `/agentscope/chat` 不返回 401（200 或 422）
- [ ] 新增单元测试全部通过
