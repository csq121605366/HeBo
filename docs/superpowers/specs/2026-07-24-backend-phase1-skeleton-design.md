# HeBo 后端 Phase 1 骨架设计

> 基于 `docs/产品设计文档.md`，交付可运行的 FastAPI 骨架。
> 版本：v1.0 · 日期：2026-07-24

## 范围

PRD 列了 7 阶段 / 34 步 / 22-29 天后端工作量。本 Phase 1 仅交付**可运行骨架**：
- FastAPI 项目脚手架
- Docker Compose（PG+pgvector + Redis + backend，Judge0 闲置 profile）
- 全部 20 实体的 SQLAlchemy 模型 + Alembic 初始迁移
- JWT 登录/刷新/me（auth 唯一全功能模块）
- 9 个路由文件的空壳端点（501，但完整契约在 Swagger 可见）
- 种子脚本注入前端 mock 的 2 个用户
- Ruff + pytest + 7 个测试用例
- 前端不动，继续用 mock

## 决策

| 决策点 | 选择 | 理由 |
|--------|------|------|
| MVP 范围 | Phase 1 骨架 | 多会话工程，先打地基 |
| 前后端衔接 | 纯后端 | 避免前端重构，Phase 2 统一接 client |
| 运行方式 | 全容器化 | 环境一致，docker compose up 即用 |
| 骨架方案 | PRD 全量骨架 | 20 模型全建 + auth 全功能 + 9 路由空壳，Swagger 即完整契约 |
| 依赖管理 | uv | AGENTS.md 规定 `uv sync` |
| 异步 | async SQLAlchemy + asyncpg | 性能与 FastAPI 一致 |
| JWT TTL | access 24h / refresh 7d | 教学场景单日使用，可配置 |
| pgvector 维度 | 1536 | OpenAI text-embedding-3-small；Phase 2 切 BGE-M3 改 1024 |
| 空壳 schema | 占位前向声明 | Swagger 显示 schema 名，Phase 2 填字段 |

## 架构

栈：FastAPI + Python 3.12 + Pydantic v2 + SQLAlchemy 2.0 async + Alembic + PostgreSQL 16 + pgvector + Redis 7 + python-jose + passlib[bcrypt]。

目录结构严格遵循 PRD 第 9 节 `backend/app/` 布局：models(8 文件 20 实体) / schemas / api(9 路由) / services / agents(空) / workers(空) / utils。

## 数据模型

20 实体按 PRD 5.1 分 8 文件。主键 UUID（pgcrypto），时间戳 `DateTime(timezone=True)`，JSONB 字段用 SQLAlchemy JSONB，`MaterialChunk.embedding` 用 `pgvector.sqlalchemy.Vector(1536)`。

索引：所有 FK 列 + `MaterialChunk.embedding` HNSW + `ExerciseAttempt(student_id, created_at)` + `ClassroomResponse(activity_id, student_id)` 复合索引。

唯一约束：`User.email`、`Class.join_code`、`ClassSession.join_code`、`LearningPath(student_id, course_id)`、`MasteryRecord(student_id, course_id, knowledge_point)`。

Alembic 一份初始迁移 `0001_initial.py`：建 `pgcrypto`+`vector` 扩展 → 全 20 表 → 全索引。

## 认证

- 密码：passlib[bcrypt]
- JWT：python-jose HS256；access 24h / refresh 7d；payload `{sub, role, exp, iat, type}`
- 端点：`POST /api/auth/login`、`POST /api/auth/refresh`、`GET /api/auth/me`（Bearer）
- 依赖：`get_db`、`get_current_user`、`require_role`、`require_admin`

## 空壳路由规范

每个空壳端点函数体 `raise HTTPException(501, "Not implemented in Phase 1")`，但完整声明路径/方法/参数/请求体 schema/响应 schema/鉴权/tags/summary。9 路由文件：students(6 端点) / sandbox(4) / teachers(20) / classroom(2) / chat(1) / admin(~20)。

Schema 策略：auth schema 完整定义；其余 Out/Create schema 占位（`class X(BaseModel): pass` + `ConfigDict(from_attributes=True)`），Phase 2 填字段。

`JobOut` 占位：`{id, status, type, progress, result_url?}`——AI 生成长任务统一轮询契约。

## 容器化

- `backend/Dockerfile`：python:3.12-slim + uv，entrypoint 跑 `alembic upgrade head` + uvicorn --reload
- `docker-compose.yml`：db(pgvector/pgvector:pg16) + redis(redis:7-alpine) + backend + judge0(profile: full 闲置)
- volume 挂载 `./backend:/app` 热重载
- `.env.example` 补 JWT_* / CORS_ORIGINS / REDIS_URL / UPLOAD_DIR

## 测试

- pytest-asyncio + httpx AsyncClient
- 事务回滚隔离
- 7 用例：login 成功/失败、refresh、me、health、health/db、空壳 501
- `bun run test:backend` = `cd backend && uv run pytest`

## 验证标准

1. `docker compose up -d` 三服务健康
2. `curl /health` + `/health/db` 200
3. Swagger `/docs` 可见 auth + 9 路由组
4. curl 登录得 token
5. `/auth/me` 带 token 200
6. 空壳端点 501
7. `bun run test:backend` 7 passed
8. `uv run ruff check .` 过

## 交付清单

- `backend/` 全目录
- `docker-compose.yml`（根目录）
- `.env.example`（根目录补字段）
- 根 `package.json` 加 `test:backend` / `lint:backend` script

## 后续阶段（非本轮）

- Phase 2：素材上传/解析/分块/embedding + RAG + AI 对话 SSE（接 OpenAI / BGE-M3）
- Phase 3：AI 出题 + 学生练习 + 掌握度
- Phase 4：Judge0 实验沙箱
- Phase 5：Socket.io 课堂实时
- Phase 6：学情 + LangGraph 工作流
- Phase 7：管理端 + 打磨
- 前后端 client 生成与 mock 替换（Phase 2 起逐页接真后端）
