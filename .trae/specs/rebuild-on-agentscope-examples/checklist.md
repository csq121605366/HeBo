# Checklist

## 阶段一：准备与备份

- [ ] `backend/_legacy_backup/` 存在，包含 `app/main.py`、`app/api/`、`app/agents/` 的备份
- [ ] `frontend/_legacy_backup/` 存在，包含 `src/`、`index.html`、`vite.config.ts`、`tsconfig*.json`、`package.json` 的备份
- [ ] `/tmp/agentscope-2.0.2/examples/agent_service/main.py` 已下载
- [ ] `/tmp/agentscope-2.0.2/examples/web_ui/frontend/` 已下载

## 依赖管理

- [ ] `backend/pyproject.toml` 的 `[project.dependencies]` 包含 `agentscope[full]>=2.0.2`
- [ ] `backend/pyproject.toml` 的 `[project.optional-dependencies].phase2` 不再包含 `langchain>=0.3`
- [ ] `backend/pyproject.toml` 的 `[project.optional-dependencies].phase2` 不再包含 `langgraph>=0.2`
- [ ] `uv sync` 成功，无版本冲突
- [ ] 全仓库无 `import langchain` / `from langchain` / `import langgraph` / `from langgraph` 残留

## 删除现有应用入口

- [ ] `backend/app/main.py` 已删除
- [ ] `backend/app/api/` 目录已删除
- [ ] `backend/app/agents/` 目录已删除
- [ ] `frontend/src/` 目录已删除
- [ ] `frontend/index.html` 已删除
- [ ] `frontend/vite.config.ts` 已删除
- [ ] `frontend/tsconfig*.json` 已删除
- [ ] `frontend/package.json` 已删除
- [ ] `backend/app/models/` 保留未动
- [ ] `backend/app/schemas/` 保留未动
- [ ] `backend/app/services/` 保留未动
- [ ] `backend/app/workers/` 保留未动
- [ ] `backend/app/utils/` 保留未动
- [ ] `backend/app/config.py` 保留未动（被扩展）
- [ ] `backend/app/database.py` 保留未动
- [ ] `backend/app/deps.py` 保留未动
- [ ] `backend/tests/` 保留未动

## 配置项扩展

- [ ] `backend/app/config.py` 包含 `AGENTSCOPE_WORKSPACE_DIR`
- [ ] `backend/app/config.py` 包含 `AGENTSCOPE_LEADER_SYSTEM_PROMPT`
- [ ] `backend/app/config.py` 包含 `AGENTSCOPE_WORKSPACE_TTL`，默认 3600.0
- [ ] `backend/app/config.py` 包含 `AGENTSCOPE_USE_REDIS_MESSAGE_BUS`，默认 True
- [ ] `backend/app/config.py` 包含 `AGENTSCOPE_QDRANT_LOCATION`，默认 `:memory:`
- [ ] `.env.example` 同步新增所有 AgentScope 配置项

## JWT 鉴权中间件

- [ ] `backend/app/agentscope_auth.py` 文件存在
- [ ] `JWTAuthMiddleware` 类实现 ASGI 中间件接口
- [ ] 携带有效 JWT 时，user_id 注入 `X-User-ID` header
- [ ] 未携带 JWT 时返回 401
- [ ] JWT 无效时返回 401
- [ ] 豁免路径（`/api/auth/login`、`/docs`、`/health` 等）不要求 JWT
- [ ] `tests/test_agentscope_auth.py` 测试通过

## Worker 模板注册

- [ ] `backend/app/agentscope_templates.py` 文件存在
- [ ] `build_sub_agent_templates()` 返回 7 个 `SubAgentTemplate`（6 个 HeBo + 1 个 explorer）
- [ ] 6 个 HeBo template 的 type 分别为：`qa`、`lecture`、`exercise`、`lab`、`assessment`、`guide`
- [ ] 每个 template 的 `system_prompt_template` 包含 `{team_name}`、`{team_description}`、`{member_name}`、`{member_description}`、`{leader_name}` 占位符
- [ ] `assessment` template 的 `permission_context` 使用 `PermissionMode.EXPLORE`
- [ ] `tests/test_agentscope_templates.py` 测试通过

## HeBo 业务能力封装为 Tool

- [ ] `backend/app/agentscope_tools.py` 文件存在
- [ ] `RAGSearchTool` 类存在，调用 `services/rag.py`
- [ ] `CourseQueryTool` 类存在，查询 `models/course.py`
- [ ] `Judge0RunTool` 类存在，调用 `services/judge0.py`
- [ ] `MineruTriggerTool` 类存在，调用 `services/mineru.py`
- [ ] `MasteryQueryTool` 类存在，查询 `models/mastery.py`
- [ ] `build_extra_agent_tools(user_id, agent_id, session_id)` 工厂函数存在
- [ ] `tests/test_agentscope_tools.py` 测试通过

## HeBo 业务路由整合

- [ ] `backend/app/agentscope_routes.py` 文件存在
- [ ] 包含 `/api/auth/*` 路由（登录/注册/刷新）
- [ ] 包含 `/api/admin/*` 路由
- [ ] 包含 `/api/chat/*` 路由（兼容前端口）
- [ ] 包含 `/api/classroom/*` 路由
- [ ] 包含 `/api/kb/*` 路由
- [ ] 包含 `/api/sandbox/*` 路由
- [ ] 包含 `/api/students/*` 路由
- [ ] 包含 `/api/teachers/*` 路由
- [ ] 复用现有 `models/`、`schemas/`、`services/`、`deps.py`
- [ ] `tests/test_agentscope_routes.py` 测试通过

## Socket.io 挂载

- [ ] `backend/app/agentscope_socketio.py` 文件存在
- [ ] `build_socketio_app()` 调用 `services/classroom_ws.py`
- [ ] Socket.io 与 AgentScope Service 并行运行不冲突

## 后端入口重写

- [ ] `backend/app/main.py` 基于 examples/agent_service/main.py 模式重写
- [ ] 使用 `RedisStorage` 连接现有 Redis
- [ ] 使用 `RedisMessageBus` 或 `InMemoryMessageBus`（按配置）
- [ ] 使用 `LocalWorkspaceManager` 指向 `settings.AGENTSCOPE_WORKSPACE_DIR`
- [ ] 使用 `CollectionPerKbManager` + `QdrantStore`
- [ ] `extra_middlewares` 包含 `JWTAuthMiddleware`
- [ ] `sub_agent_templates` 包含 7 个 template
- [ ] `extra_agent_tools` 工厂返回 HeBo 业务工具
- [ ] 挂载 HeBo 业务路由到 `/api` 前缀
- [ ] 挂载 Socket.io 到 `/socket.io` 路径
- [ ] 包含 `/health` 与 `/health/db` 端点
- [ ] `lifespan` 中创建 PG 扩展 + 沙箱清理任务 + 注册 hebo-leader
- [ ] `register_default_leader(storage)` 函数存在，幂等
- [ ] `tests/test_main.py` 测试通过

## 前端基座替换

- [ ] `frontend/src/` 来自 examples/web_ui/frontend/src/
- [ ] `frontend/index.html` 来自 examples
- [ ] `frontend/vite.config.ts` 来自 examples，proxy 调整为 `/api` → `http://localhost:8000`
- [ ] `frontend/tsconfig*.json` 来自 examples
- [ ] `frontend/package.json` 来自 examples + HeBo 扩展依赖
- [ ] `frontend/components.json` 来自 examples
- [ ] `pnpm install` 成功

## 前端依赖扩展

- [ ] `frontend/package.json` 包含 `socket.io-client@^4.8`
- [ ] `frontend/package.json` 包含 `@monaco-editor/react@^4.6`
- [ ] `frontend/package.json` 包含 `echarts@^5.5`
- [ ] `frontend/package.json` 包含 `zustand@^5.0`（可选）

## 前端 lib 工具

- [ ] `frontend/src/lib/socket.ts` 存在，Socket.io 客户端封装
- [ ] `frontend/src/lib/monaco.tsx` 存在，Monaco Editor 包装
- [ ] `frontend/src/lib/echarts.tsx` 存在，ECharts 包装
- [ ] `frontend/src/lib/hebo-api.ts` 存在，HeBo 业务 API 客户端
- [ ] `frontend/src/lib/auth.ts` 存在，JWT token 管理

## 前端业务页面

- [ ] `frontend/src/pages/login/LoginPage.tsx` 存在
- [ ] `frontend/src/pages/role-select/RoleSelectPage.tsx` 存在
- [ ] `frontend/src/pages/admin/` 包含 5 个页面（Layout/Users/Models/Monitoring/Sandbox）
- [ ] `frontend/src/pages/teacher/` 包含 9 个页面（Dashboard/Courses/Materials/Exercises/Labs/Students/Analytics/Classroom/Workspace）
- [ ] `frontend/src/pages/student/` 包含 6 个页面（Courses/JoinClass/Classroom/Lab/Workspace/Profile）
- [ ] `frontend/src/pages/common/KnowledgeBase.tsx` 存在
- [ ] `frontend/src/pages/common/Settings.tsx` 存在
- [ ] 页面优先复用 examples 的 `components/ui/`

## 前端路由整合

- [ ] `frontend/src/App.tsx` 保留 examples 路由（`/chat`、`/schedule`、`/credential`、`/knowledge`、`/setup`）
- [ ] `frontend/src/App.tsx` 新增 HeBo 路由（`/login`、`/role-select`、`/admin/*`、`/teacher/*`、`/student/*`、`/common/*`）
- [ ] 路由守卫：未登录跳转 `/login`
- [ ] 已登录按角色跳转 `/{role}/dashboard`
- [ ] 保留 `OnbordaProvider` + `UploadProvider` + `Toaster`

## 前端组件

- [ ] `frontend/src/components/shell/AppShell.tsx` 存在
- [ ] `frontend/src/components/shell/Sidebar.tsx` 存在
- [ ] `frontend/src/components/shell/Topbar.tsx` 存在
- [ ] `frontend/src/components/chat/ChatPanel.tsx` 存在
- [ ] 复用 examples 的 `components/ui/`、`components/chat/`、`components/markdown/`、`components/team/`

## 兼容性

- [ ] `backend/app/models/` 未被修改
- [ ] `backend/app/schemas/` 未被修改
- [ ] `backend/app/services/` 未被修改
- [ ] `backend/app/workers/` 未被修改
- [ ] `backend/app/utils/` 未被修改
- [ ] `backend/app/database.py` 未被修改
- [ ] `backend/app/deps.py` 未被修改
- [ ] `backend/tests/` 现有测试未被修改

## 回归验证

- [ ] `bun run lint:backend` 通过
- [ ] `bun run test:backend` 全部通过，数量不少于现有 75 + 新增
- [ ] `pnpm lint`（frontend）通过
- [ ] `pnpm build`（frontend）通过
- [ ] 启动后端，`/health` 返回 200
- [ ] `/docs` 返回融合 OpenAPI 文档
- [ ] `/api/auth/login` 可登录并返回 JWT
- [ ] 携带 JWT 访问 `/chat` 不返回 401
- [ ] `/socket.io` 可连接
- [ ] 前端 `pnpm dev` 启动，可访问 `/login`
- [ ] 前端登录后可访问 `/{role}/dashboard`
- [ ] examples 的 `/chat` 页与 HeBo 业务页共存
- [ ] `_legacy_backup/` 已删除（验证通过后）
