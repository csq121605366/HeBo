# Tasks

- [ ] Task 1: 依赖管理：在 `backend/pyproject.toml` 中新增 `agentscope[full]>=2.0.2`，移除 `langchain>=0.3` 和 `langgraph>=0.2`
  - [ ] SubTask 1.1: 编辑 `backend/pyproject.toml`，将 `agentscope[full]>=2.0.2` 加入 `[project.dependencies]`
  - [ ] SubTask 1.2: 从 `[project.optional-dependencies].phase2` 删除 `langchain>=0.3` 和 `langgraph>=0.2` 两行
  - [ ] SubTask 1.3: 运行 `uv sync` 验证依赖可安装，无版本冲突
  - [ ] SubTask 1.4: 验证 `ruff check backend/app` 通过

- [ ] Task 2: 配置项：在 `backend/app/config.py` 中新增 AgentScope 相关配置
  - [ ] SubTask 2.1: 新增 `AGENTSCOPE_MOUNT_PATH: str = "/agentscope"`
  - [ ] SubTask 2.2: 新增 `AGENTSCOPE_WORKSPACE_DIR: str = "/tmp/hebo-agentscope-workspaces"`
  - [ ] SubTask 2.3: 新增 `AGENTSCOPE_LEADER_SYSTEM_PROMPT: str`，默认值为中文 prompt，引导 Leader 根据用户请求类型派生对应 worker
  - [ ] SubTask 2.4: 新增 `AGENTSCOPE_WORKSPACE_TTL: float = 3600.0`
  - [ ] SubTask 2.5: 同步更新 `.env.example`

- [ ] Task 3: 新增 `backend/app/agentscope_auth.py`：JWT 鉴权中间件
  - [ ] SubTask 3.1: 实现 `JWTAuthMiddleware` ASGI 中间件类，构造参数接收 `secret_key`、`algorithm`
  - [ ] SubTask 3.2: 中间件解析请求的 `Authorization: Bearer <token>` header，使用 `python-jose` 解码 JWT
  - [ ] SubTask 3.3: 提取 `sub` 字段作为 user_id，注入到请求 header 的 `X-User-ID`
  - [ ] SubTask 3.4: 未携带 JWT 或 JWT 无效时返回 401 Unauthorized JSON 响应
  - [ ] SubTask 3.5: 跳过非 `/agentscope` 路径的请求（透传给后续中间件）
  - [ ] SubTask 3.6: 跳过 `/agentscope/docs`、`/agentscope/openapi.json`、`/agentscope/credential/schemas` 等文档/发现端点（可选，便于调试）
  - [ ] SubTask 3.7: 单元测试 `tests/test_agentscope_auth.py`：有效 JWT 通过、无效 JWT 返回 401、无 JWT 返回 401、非 /agentscope 路径透传

- [ ] Task 4: 新增 `backend/app/agentscope_templates.py`：注册 6 个 SubAgentTemplate
  - [ ] SubTask 4.1: 定义 `_QA_SYSTEM_PROMPT_TEMPLATE`，引导 worker 作为高校编程课程答疑助手，使用苏格拉底式引导，基于双库 RAG 回答
  - [ ] SubTask 4.2: 定义 `_LECTURE_SYSTEM_PROMPT_TEMPLATE`，引导 worker 生成 markdown 讲义（含 # 标题、## 章节、示例代码、课后任务）
  - [ ] SubTask 4.3: 定义 `_EXERCISE_SYSTEM_PROMPT_TEMPLATE`，引导 worker 输出严格 JSON 数组（stem/options/answer/explanation）
  - [ ] SubTask 4.4: 定义 `_LAB_SYSTEM_PROMPT_TEMPLATE`，引导 worker 设计实验任务（场景/要求/ starter_code/预期输出）
  - [ ] SubTask 4.5: 定义 `_ASSESSMENT_SYSTEM_PROMPT_TEMPLATE`，引导 worker 生成学情分析与干预建议数组
  - [ ] SubTask 4.6: 定义 `_GUIDE_SYSTEM_PROMPT_TEMPLATE`，引导 worker 规划学习路径节点序列
  - [ ] SubTask 4.7: 实现 `build_sub_agent_templates() -> list[SubAgentTemplate]`，返回 6 个 template，每个配置 `type`、`description`、`system_prompt_template`、`permission_context`、`react_config`
  - [ ] SubTask 4.8: qa/lecture/exercise/lab/guide 使用默认 `PermissionContext()`；assessment 使用 `PermissionMode.EXPLORE`（只读）
  - [ ] SubTask 4.9: 单元测试 `tests/test_agentscope_templates.py`：返回 6 个 template；type 唯一；system_prompt_template 含所有占位符

- [ ] Task 5: 新增 `backend/app/agentscope_service.py`：构造 AgentScope FastAPI 子应用
  - [ ] SubTask 5.1: 实现 `build_agentscope_app() -> FastAPI`，调用 `agentscope.app.create_app(...)`
  - [ ] SubTask 5.2: 传入 `RedisStorage(host=..., port=...)` 与 `RedisMessageBus(host=..., port=...)`，从 `settings.REDIS_URL` 解析
  - [ ] SubTask 5.3: 传入 `LocalWorkspaceManager(basedir=settings.AGENTSCOPE_WORKSPACE_DIR, ttl=settings.AGENTSCOPE_WORKSPACE_TTL)`
  - [ ] SubTask 5.4: 传入 `extra_middlewares=[JWTAuthMiddleware(secret_key=settings.SECRET_KEY, algorithm=settings.ALGORITHM)]`
  - [ ] SubTask 5.5: 传入 `sub_agent_templates=build_sub_agent_templates()`
  - [ ] SubTask 5.6: 实现 `extra_agent_tools` 工厂，根据 `settings.LLM_ENABLE_*` 返回 `BuiltinDashScopeTool` 列表（web_search/web_extractor/code_interpreter）
  - [ ] SubTask 5.7: 实现 `BuiltinDashScopeTool(ToolBase)` 包装类，`__call__` 抛 NotImplementedError（由 DashScope 服务端执行）
  - [ ] SubTask 5.8: 单元测试 `tests/test_agentscope_service.py`：`build_agentscope_app()` 返回 FastAPI 实例；包含 `/chat` 路由；包含 `/sessions/{id}/stream` 路由

- [ ] Task 6: 改造 `backend/app/main.py`：挂载 AgentScope 子应用
  - [ ] SubTask 6.1: 在 `main.py` 中 import `build_agentscope_app`
  - [ ] SubTask 6.2: 在 `app` 创建后调用 `app.mount(settings.AGENTSCOPE_MOUNT_PATH, build_agentscope_app())`
  - [ ] SubTask 6.3: 验证现有路由（`/api/*`、`/health`、`/socket.io`）不受影响
  - [ ] SubTask 6.4: 验证 `GET /agentscope/docs` 返回 AgentScope OpenAPI 文档
  - [ ] SubTask 6.5: 验证 `GET /agentscope/credential/schemas` 返回凭据 schema 列表

- [ ] Task 7: 注册默认 Leader 智能体（启动时自动注册）
  - [ ] SubTask 7.1: 在 `agentscope_service.py` 中实现 `register_default_leader(storage)` async 函数
  - [ ] SubTask 7.2: 调用 `storage` 检查是否已存在 `hebo-leader` 智能体，若存在则跳过
  - [ ] SubTask 7.3: 若不存在，构造 `Agent` 记录（name="hebo-leader"、system_prompt=settings.AGENTSCOPE_LEADER_SYSTEM_PROMPT），通过 storage 注册
  - [ ] SubTask 7.4: 在 `main.py` 的 `lifespan` 中 await `register_default_leader(storage)`
  - [ ] SubTask 7.5: Leader system_prompt 内容：引导 Leader 根据用户请求类型（问答/讲义/出题/实验/学情/学习路径）使用 `TeamCreate` + `AgentCreate(subagent_type=...)` 派生对应 worker，通过 `TeamSay` 收集结果后汇总返回；简单问候可直接回复
  - [ ] SubTask 7.6: 单元测试 `tests/test_agentscope_leader.py`：注册后 `hebo-leader` 存在；重复注册幂等

- [ ] Task 8: 全量回归验证
  - [ ] SubTask 8.1: `bun run lint:backend` 通过（ruff check + format）
  - [ ] SubTask 8.2: `bun run test:backend` 全部通过，数量不少于 75
  - [ ] SubTask 8.3: 验证 `api/chat.py`、`api/students.py`、`workers/generation.py` 三个调用方文件未修改
  - [ ] SubTask 8.4: 启动后端服务，验证 `GET /agentscope/docs` 可访问
  - [ ] SubTask 8.5: 验证 `GET /agentscope/credential/schemas` 返回 200
  - [ ] SubTask 8.6: 验证未携带 JWT 访问 `/agentscope/chat` 返回 401
  - [ ] SubTask 8.7: 验证携带有效 JWT 访问 `/agentscope/chat` 返回 200 或 422（参数错误）
  - [ ] SubTask 8.8: 新增单元测试全部通过

# Task Dependencies

- Task 1（依赖管理）→ 所有后续 Task 依赖 agentscope 已安装
- Task 2（配置项）→ Task 5、Task 7 依赖配置
- Task 3（JWT 中间件）→ Task 5 依赖此中间件
- Task 4（templates）→ Task 5 依赖 templates
- Task 5（service 构造）依赖 Task 2/3/4
- Task 6（main.py 挂载）依赖 Task 5
- Task 7（Leader 注册）依赖 Task 5/6
- Task 8（回归验证）依赖 Task 1-7 全部完成
