# Tasks

# 阶段一：准备与备份

- [ ] Task 1: 备份现有代码与下载 examples
  - [ ] SubTask 1.1: 在 `backend/_legacy_backup/` 创建 `app/main.py`、`app/api/`、`app/agents/` 的备份副本（仅这些将被删除的文件）
  - [ ] SubTask 1.2: 在 `frontend/_legacy_backup/` 创建 `src/`、`index.html`、`vite.config.ts`、`tsconfig*.json`、`package.json` 的备份副本
  - [ ] SubTask 1.3: 通过 `git clone --depth 1 --branch 2.0.2 https://github.com/agentscope-ai/agentscope.git /tmp/agentscope-2.0.2` 下载 2.0.2 tag 的 examples（避免 main 分支版本漂移）
  - [ ] SubTask 1.4: 复制 `/tmp/agentscope-2.0.2/examples/agent_service/main.py` 到 `backend/_legacy_backup/agentscope_example_main.py` 作为参考
  - [ ] SubTask 1.5: 复制 `/tmp/agentscope-2.0.2/examples/web_ui/` 整体到 `frontend/_legacy_backup/web_ui_example/` 作为参考

- [ ] Task 2: 依赖管理：更新 `backend/pyproject.toml`
  - [ ] SubTask 2.1: 将 `agentscope[full]>=2.0.2` 加入 `[project.dependencies]`
  - [ ] SubTask 2.2: 从 `[project.optional-dependencies].phase2` 删除 `langchain>=0.3` 和 `langgraph>=0.2`
  - [ ] SubTask 2.3: 运行 `uv sync` 验证依赖可安装，无版本冲突
  - [ ] SubTask 2.4: 验证现有 `backend/tests/` 仍可运行（不引入新错误）

- [ ] Task 3: 删除现有应用入口与前端
  - [ ] SubTask 3.1: 删除 `backend/app/main.py`
  - [ ] SubTask 3.2: 删除 `backend/app/api/` 整个目录
  - [ ] SubTask 3.3: 删除 `backend/app/agents/` 整个目录
  - [ ] SubTask 3.4: 删除 `frontend/src/` 整个目录
  - [ ] SubTask 3.5: 删除 `frontend/index.html`、`frontend/vite.config.ts`、`frontend/tsconfig.json`、`frontend/tsconfig.app.json`、`frontend/tsconfig.node.json`、`frontend/package.json`、`frontend/components.json`（如有）
  - [ ] SubTask 3.6: 验证 `backend/app/{models,schemas,services,workers,utils,config.py,database.py,deps.py}` 保留未动
  - [ ] SubTask 3.7: 验证 `backend/tests/` 保留未动

# 阶段二：后端基于 examples 重建

- [ ] Task 4: 配置项扩展：在 `backend/app/config.py` 新增 AgentScope 配置
  - [ ] SubTask 4.1: 新增 `AGENTSCOPE_WORKSPACE_DIR: str = "/tmp/hebo-agentscope-workspaces"`
  - [ ] SubTask 4.2: 新增 `AGENTSCOPE_LEADER_SYSTEM_PROMPT: str`，默认值为中文 prompt，引导 Leader 根据用户请求类型派生对应 worker
  - [ ] SubTask 4.3: 新增 `AGENTSCOPE_WORKSPACE_TTL: float = 3600.0`
  - [ ] SubTask 4.4: 新增 `AGENTSCOPE_USE_REDIS_MESSAGE_BUS: bool = True`
  - [ ] SubTask 4.5: 新增 `AGENTSCOPE_QDRANT_LOCATION: str = ":memory:"`
  - [ ] SubTask 4.6: 同步更新 `.env.example`

- [ ] Task 5: 新增 `backend/app/agentscope_auth.py`：JWT 鉴权中间件
  - [ ] SubTask 5.1: 实现 `JWTAuthMiddleware` ASGI 中间件类，构造参数接收 `secret_key`、`algorithm`、`exempt_paths`（豁免路径列表）
  - [ ] SubTask 5.2: 中间件解析请求的 `Authorization: Bearer <token>` header，使用 `python-jose` 解码 JWT
  - [ ] SubTask 5.3: 提取 `sub` 字段作为 user_id，注入到请求 header 的 `X-User-ID`
  - [ ] SubTask 5.4: 未携带 JWT 或 JWT 无效时返回 401 Unauthorized JSON 响应
  - [ ] SubTask 5.5: 豁免路径：`/api/auth/login`、`/api/auth/register`、`/docs`、`/openapi.json`、`/health`、`/health/db`、`/redoc`
  - [ ] SubTask 5.6: 单元测试 `tests/test_agentscope_auth.py`：有效 JWT 通过、无效 JWT 返回 401、无 JWT 返回 401、豁免路径通过

- [ ] Task 6: 新增 `backend/app/agentscope_templates.py`：6 个 SubAgentTemplate
  - [ ] SubTask 6.1: 定义 `_QA_SYSTEM_PROMPT_TEMPLATE`：高校编程课程答疑助手，苏格拉底式引导，使用 RAGSearchTool
  - [ ] SubTask 6.2: 定义 `_LECTURE_SYSTEM_PROMPT_TEMPLATE`：生成 markdown 讲义（# 标题、## 章节、示例代码、课后任务）
  - [ ] SubTask 6.3: 定义 `_EXERCISE_SYSTEM_PROMPT_TEMPLATE`：输出严格 JSON 数组（stem/options/answer/explanation）
  - [ ] SubTask 6.4: 定义 `_LAB_SYSTEM_PROMPT_TEMPLATE`：设计实验任务，使用 Judge0RunTool 验证
  - [ ] SubTask 6.5: 定义 `_ASSESSMENT_SYSTEM_PROMPT_TEMPLATE`：生成学情分析与干预建议，使用 MasteryQueryTool
  - [ ] SubTask 6.6: 定义 `_GUIDE_SYSTEM_PROMPT_TEMPLATE`：规划学习路径节点序列
  - [ ] SubTask 6.7: 实现 `build_sub_agent_templates() -> list[SubAgentTemplate]`，返回 6 个 template + 1 个 `explorer`（来自 examples）
  - [ ] SubTask 6.8: qa/lecture/exercise/lab/guide 使用默认 `PermissionContext()`；assessment 使用 `PermissionMode.EXPLORE`
  - [ ] SubTask 6.9: 单元测试 `tests/test_agentscope_templates.py`：返回 7 个 template；type 唯一；占位符齐全

- [ ] Task 7: 新增 `backend/app/agentscope_tools.py`：HeBo 业务能力封装为 ToolBase
  - [ ] SubTask 7.1: 实现 `RAGSearchTool(ToolBase)`：调用 `services/rag.py` 的 `hybrid_rag`，input_schema 接收 `query`/`course_id`/`top_k`
  - [ ] SubTask 7.2: 实现 `CourseQueryTool(ToolBase)`：查询 `models/course.py` 的 Course/Class，input_schema 接收 `query_type`（courses/classes/students）
  - [ ] SubTask 7.3: 实现 `Judge0RunTool(ToolBase)`：调用 `services/judge0.py` 的 `run_code`，input_schema 接收 `code`/`language`/`test_cases`
  - [ ] SubTask 7.4: 实现 `MineruTriggerTool(ToolBase)`：调用 `services/mineru.py` 触发解析，返回 job_id
  - [ ] SubTask 7.5: 实现 `MasteryQueryTool(ToolBase)`：查询 `models/mastery.py` 的 MasteryRecord，input_schema 接收 `student_id`/`course_id`
  - [ ] SubTask 7.6: 每个工具的 `check_permissions` 返回 `PermissionBehavior.ALLOW`（信任内部工具）
  - [ ] SubTask 7.7: 每个工具的 `__call__` 返回 `ToolChunk(content=[TextBlock(text=...)])`
  - [ ] SubTask 7.8: 实现 `build_extra_agent_tools(user_id, agent_id, session_id)` 工厂函数，根据 agent_id 返回对应工具列表
  - [ ] SubTask 7.9: 单元测试 `tests/test_agentscope_tools.py`：每个工具的 input_schema 正确；`__call__` 返回 ToolChunk

- [ ] Task 8: 新增 `backend/app/agentscope_routes.py`：整合 HeBo 业务路由
  - [ ] SubTask 8.1: 创建 `APIRouter(prefix="/api")`，从备份的 `_legacy_backup/app/api/` 中迁移 9 个路由文件的逻辑
  - [ ] SubTask 8.2: 整合 `auth.py`（登录/注册/刷新）→ `/api/auth/*`
  - [ ] SubTask 8.3: 整合 `admin.py` → `/api/admin/*`
  - [ ] SubTask 8.4: 整合 `chat.py`（兼容前端口，内部转调 AgentScope `/chat`）→ `/api/chat/*`
  - [ ] SubTask 8.5: 整合 `classroom.py` → `/api/classroom/*`
  - [ ] SubTask 8.6: 整合 `kb.py` → `/api/kb/*`
  - [ ] SubTask 8.7: 整合 `sandbox.py` → `/api/sandbox/*`
  - [ ] SubTask 8.8: 整合 `students.py` → `/api/students/*`
  - [ ] SubTask 8.9: 整合 `teachers.py` → `/api/teachers/*`
  - [ ] SubTask 8.10: 整合 `courses.py`（如有）→ `/api/courses/*`
  - [ ] SubTask 8.11: 复用现有 `models/`、`schemas/`、`services/`、`deps.py`（get_db、get_current_user）
  - [ ] SubTask 8.12: 单元测试 `tests/test_agentscope_routes.py`：每个路由组至少 1 个 happy path 测试

- [ ] Task 9: 新增 `backend/app/agentscope_socketio.py`：Socket.io 挂载
  - [ ] SubTask 9.1: 实现 `build_socketio_app()` 调用 `services/classroom_ws.py` 的 `create_socketio_asgi_app()`
  - [ ] SubTask 9.2: 验证 Socket.io 与 AgentScope Service 并行运行不冲突

- [ ] Task 10: 重写 `backend/app/main.py`：基于 examples/agent_service/main.py
  - [ ] SubTask 10.1: import `create_app`、`SubAgentTemplate`、`RedisStorage`、`RedisMessageBus`/`InMemoryMessageBus`、`LocalWorkspaceManager`、`CollectionPerKbManager`、`QdrantStore`
  - [ ] SubTask 10.2: 构造 `storage = RedisStorage(host=..., port=...)`，从 `settings.REDIS_URL` 解析
  - [ ] SubTask 10.3: 构造 `message_bus = RedisMessageBus(...)` 或 `InMemoryMessageBus()`，按 `settings.AGENTSCOPE_USE_REDIS_MESSAGE_BUS` 切换
  - [ ] SubTask 10.4: 构造 `workspace_manager = LocalWorkspaceManager(basedir=settings.AGENTSCOPE_WORKSPACE_DIR, ttl=settings.AGENTSCOPE_WORKSPACE_TTL)`
  - [ ] SubTask 10.5: 构造 `vector_store = QdrantStore(location=settings.AGENTSCOPE_QDRANT_LOCATION)`
  - [ ] SubTask 10.6: 构造 `kb_manager = CollectionPerKbManager(storage=storage, vector_store=vector_store)`
  - [ ] SubTask 10.7: 调用 `app = create_app(storage=..., message_bus=..., workspace_manager=..., knowledge_base_manager=..., sub_agent_templates=build_sub_agent_templates(), extra_middlewares=[Middleware(JWTAuthMiddleware, ...)], extra_agent_tools=build_extra_agent_tools)`
  - [ ] SubTask 10.8: 挂载 HeBo 业务路由：`app.include_router(agentscope_routes.router)`
  - [ ] SubTask 10.9: 挂载 Socket.io：`app.mount("/socket.io", build_socketio_app())`
  - [ ] SubTask 10.10: 添加 `/health` 与 `/health/db` 端点
  - [ ] SubTask 10.11: 在 `lifespan` 中确保 PG 扩展（pgcrypto/vector）存在，启动沙箱清理后台任务
  - [ ] SubTask 10.12: 实现 `register_default_leader(storage)` 并在 lifespan 中调用
  - [ ] SubTask 10.13: 单元测试 `tests/test_main.py`：app 启动后 `/health` 返回 200；`/docs` 返回 200；`/api/auth/login` 路由存在

# 阶段三：前端基于 examples/web_ui 重建

- [ ] Task 11: 复制 examples/web_ui/frontend 到 frontend/
  - [ ] SubTask 11.1: 复制 `/tmp/agentscope-2.0.2/examples/web_ui/frontend/src/` 到 `frontend/src/`
  - [ ] SubTask 11.2: 复制 `/tmp/agentscope-2.0.2/examples/web_ui/frontend/index.html` 到 `frontend/index.html`
  - [ ] SubTask 11.3: 复制 `/tmp/agentscope-2.0.2/examples/web_ui/frontend/vite.config.ts` 到 `frontend/vite.config.ts`
  - [ ] SubTask 11.4: 复制 `/tmp/agentscope-2.0.2/examples/web_ui/frontend/tsconfig*.json` 到 `frontend/`
  - [ ] SubTask 11.5: 复制 `/tmp/agentscope-2.0.2/examples/web_ui/frontend/package.json` 到 `frontend/package.json`
  - [ ] SubTask 11.6: 复制 `/tmp/agentscope-2.0.2/examples/web_ui/frontend/components.json` 到 `frontend/components.json`
  - [ ] SubTask 11.7: 复制 `/tmp/agentscope-2.0.2/examples/web_ui/frontend/eslint.config.js` 到 `frontend/`
  - [ ] SubTask 11.8: 调整 `vite.config.ts` 的 proxy：`/api` 代理到 `http://localhost:8000`（Python 后端），移除 Express 3000 代理
  - [ ] SubTask 11.9: 运行 `pnpm install` 验证依赖可安装

- [ ] Task 12: 扩展 frontend/package.json：新增 HeBo 业务依赖
  - [ ] SubTask 12.1: 新增 `socket.io-client@^4.8`
  - [ ] SubTask 12.2: 新增 `@monaco-editor/react@^4.6`
  - [ ] SubTask 12.3: 新增 `echarts@^5.5`
  - [ ] SubTask 12.4: 新增 `zustand@^5.0`（可选）
  - [ ] SubTask 12.5: 运行 `pnpm install` 验证

- [ ] Task 13: 新增 frontend/src/lib：HeBo 业务工具
  - [ ] SubTask 13.1: 新增 `frontend/src/lib/socket.ts`：Socket.io 客户端封装（参考备份 `_legacy_backup/src/lib/socket.ts`）
  - [ ] SubTask 13.2: 新增 `frontend/src/lib/monaco.tsx`：Monaco Editor 包装组件
  - [ ] SubTask 13.3: 新增 `frontend/src/lib/echarts.tsx`：ECharts 包装组件
  - [ ] SubTask 13.4: 新增 `frontend/src/lib/hebo-api.ts`：HeBo 业务 API 客户端（`/api/auth/*`、`/api/courses/*` 等），与 examples 的 `api/client.ts` 并存
  - [ ] SubTask 13.5: 新增 `frontend/src/lib/auth.ts`：JWT token 管理（localStorage + axios 拦截器）

- [ ] Task 14: 新增 frontend/src/pages：HeBo 业务页面
  - [ ] SubTask 14.1: 新增 `frontend/src/pages/login/LoginPage.tsx`：JWT 登录页（参考备份）
  - [ ] SubTask 14.2: 新增 `frontend/src/pages/role-select/RoleSelectPage.tsx`：角色选择页
  - [ ] SubTask 14.3: 新增 `frontend/src/pages/admin/`：AdminLayout/Users/Models/Monitoring/Sandbox（5 个页面，参考备份）
  - [ ] SubTask 14.4: 新增 `frontend/src/pages/teacher/`：Dashboard/Courses/Materials/Exercises/Labs/Students/Analytics/Classroom/Workspace（9 个页面，参考备份）
  - [ ] SubTask 14.5: 新增 `frontend/src/pages/student/`：Courses/JoinClass/Classroom/Lab/Workspace/Profile（6 个页面，参考备份）
  - [ ] SubTask 14.6: 新增 `frontend/src/pages/common/KnowledgeBase.tsx`：扩展 examples 的 knowledge 页，集成 HeBo KB（MinerU 上传 + 个人 KB）
  - [ ] SubTask 14.7: 新增 `frontend/src/pages/common/Settings.tsx`：用户设置页
  - [ ] SubTask 14.8: 每个页面优先复用 examples 的 `components/ui/`（shadcn radix-nova）

- [ ] Task 15: 改造 frontend/src/App.tsx：整合路由
  - [ ] SubTask 15.1: 保留 examples 的路由：`/chat`、`/schedule`、`/credential`、`/knowledge`、`/setup`
  - [ ] SubTask 15.2: 新增 HeBo 路由：`/login`、`/role-select`、`/admin/*`、`/teacher/*`、`/student/*`、`/common/knowledge`、`/common/settings`
  - [ ] SubTask 15.3: 添加路由守卫：未登录跳转 `/login`；已登录按角色跳转 `/{role}/dashboard`
  - [ ] SubTask 15.4: 保留 `OnbordaProvider` + `UploadProvider` + `Toaster`

- [ ] Task 16: 改造 frontend/src/components：新增 HeBo 特有组件
  - [ ] SubTask 16.1: 新增 `frontend/src/components/shell/AppShell.tsx`：HeBo 应用框架（侧边栏 + 顶栏），参考备份
  - [ ] SubTask 16.2: 新增 `frontend/src/components/shell/Sidebar.tsx`：按角色显示导航
  - [ ] SubTask 16.3: 新增 `frontend/src/components/shell/Topbar.tsx`：用户信息 + 登出
  - [ ] SubTask 16.4: 新增 `frontend/src/components/chat/ChatPanel.tsx`：HeBo 问答面板（集成 examples 的 chat 组件 + HeBo 引用展示）
  - [ ] SubTask 16.5: 复用 examples 的 `components/ui/`、`components/chat/`、`components/markdown/`、`components/team/` 等

# 阶段四：集成与验证

- [ ] Task 17: 全量回归验证
  - [ ] SubTask 17.1: `bun run lint:backend` 通过（ruff check + format）
  - [ ] SubTask 17.2: `bun run test:backend` 全部通过，数量不少于现有 75 个 + 新增 agentscope 测试
  - [ ] SubTask 17.3: `pnpm lint`（frontend）通过
  - [ ] SubTask 17.4: `pnpm build`（frontend）通过
  - [ ] SubTask 17.5: 启动后端 `python -m app.main`，验证 `/health` 返回 200
  - [ ] SubTask 17.6: 验证 `/docs` 返回 AgentScope + HeBo 融合的 OpenAPI 文档
  - [ ] SubTask 17.7: 验证 `/api/auth/login` 可登录并返回 JWT
  - [ ] SubTask 17.8: 验证携带 JWT 访问 `/chat` 不返回 401
  - [ ] SubTask 17.9: 验证 `/socket.io` Socket.io 端点可连接
  - [ ] SubTask 17.10: 验证前端 `pnpm dev` 启动，可访问 `/login`
  - [ ] SubTask 17.11: 验证前端登录后可访问 `/{role}/dashboard`
  - [ ] SubTask 17.12: 验证 examples 的 `/chat` 页与 HeBo 业务页共存
  - [ ] SubTask 17.13: 删除 `_legacy_backup/` 目录（验证通过后）

# Task Dependencies

- Task 1（备份与下载）→ 所有后续 Task 依赖 examples 代码已下载
- Task 2（依赖管理）→ Task 4-10 依赖 agentscope 已安装
- Task 3（删除现有）→ Task 10/11 依赖已删除
- Task 4（配置项）→ Task 10 依赖配置
- Task 5（JWT 中间件）→ Task 10 依赖此中间件
- Task 6（templates）→ Task 10 依赖 templates
- Task 7（tools）→ Task 10 依赖 tools
- Task 8（routes）→ Task 10 依赖 routes
- Task 9（socketio）→ Task 10 依赖 socketio
- Task 10（main.py 重写）依赖 Task 4/5/6/7/8/9
- Task 11（复制 examples 前端）→ Task 12-16 依赖前端基座
- Task 12（前端依赖扩展）→ Task 13-16 依赖新依赖
- Task 13（lib 工具）→ Task 14/15/16 依赖 lib
- Task 14（业务页面）→ Task 15 依赖页面存在
- Task 15（路由整合）依赖 Task 14
- Task 16（组件）可与 Task 14 并行
- Task 17（回归验证）依赖 Task 1-16 全部完成
