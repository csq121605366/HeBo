# HeBo 高校多角色教学智能体平台

HeBo 是面向高校课堂的多角色教学智能体平台。产品以教师主导的课前、课中、课后教学闭环为核心，让 AI 成为教师的备课、课堂协同与教学复盘工具，而不是替代教师组织学生完全自主学习。

本仓库基于 [fastapi/full-stack-fastapi-template](https://github.com/fastapi/full-stack-fastapi-template) 二次开发，采用单仓库管理后端、前端、产品文档和早期交互原型。

## Monorepo 结构

| 路径 | 用途 |
| --- | --- |
| `backend/` | FastAPI、SQLModel、Alembic、PostgreSQL 后端与 Pytest 测试 |
| `frontend/` | React 19、Vite、TanStack Router/Query、Tailwind CSS 前端 |
| `docs/` | 产品需求、产品优化、原型设计和研发实施文档 |
| `teaching-platform/` | 前期静态交互原型，仅作为设计与流程参考 |
| `scripts/` | OpenAPI 客户端生成、测试和部署辅助脚本 |
| `compose*.yml` | 本地开发与生产部署的 Docker Compose 配置 |

## 环境要求

- Docker Desktop 27+
- Bun 1.3+
- uv 0.11+
- Python 3.14（由 `.python-version` 与 uv 管理）

## 首次初始化

```powershell
Copy-Item .env.example .env
uv sync
bun install
uv run prek install -f
```

请在启动前替换 `.env` 中所有 `change-me` 值。真实 `.env` 只用于本地环境，不应提交到 Git。

## 开发实施

### 启动完整开发环境

完整技术栈推荐通过 Docker Compose 启动：

```powershell
bun run stack:up
```

默认服务地址：

- 前端：<http://localhost:5173>
- 后端 API：<http://localhost:8500>
- OpenAPI 文档：<http://localhost:8500/docs>
- Adminer：<http://localhost:8401>
- Mailcatcher：<http://localhost:1080>
- Traefik 控制台：<http://localhost:8400>

查看全部服务或单个服务的日志：

```powershell
docker compose logs -f
docker compose logs -f backend
```

停止服务但保留数据库数据：

```powershell
bun run stack:down
```

### 热更新开发

日常开发推荐只使用 Docker 运行 PostgreSQL 和 Mailcatcher，后端、前端在宿主机上运行，以获得更快的热更新：

```powershell
docker compose up -d --wait db mailcatcher
bun run dev:backend
bun run dev:frontend
```

也可以单独启动前端：

```powershell
bun run dev
```

如果完整 Compose 栈已经运行，需要先停止对应容器再启动本地开发服务器：

```powershell
docker compose stop backend frontend
bun run dev:backend
bun run dev:frontend
```

### 业务开发顺序

当前底座仍包含官方模板的用户与 Item 示例。HeBo 业务能力建议按以下顺序实施：

1. 基础平台：组织、教师、学生、课程、班级和角色权限。
2. 教学设计：教学单元、教学方案、教学步骤和课程资源。
3. 课前流程：任务发布、学生提交和学情诊断。
4. 课堂主链路：课堂场次、教师控制台和课堂状态机。
5. 实时互动：WebSocket 或 SSE、学生响应和实时统计。
6. AI 教学副驾：RAG、教师智能体和受约束学生智能体。
7. 课后闭环：教学复盘、补强任务和评估报告。

详细领域模型、API 和里程碑参见 [研发实施技术文档](docs/高校多角色教学智能体研发实施技术文档.md)。

单项后端功能按照以下链路开发：

```text
SQLModel 数据模型
→ Alembic 数据库迁移
→ Pydantic 请求和响应模型
→ CRUD/Service 业务逻辑
→ FastAPI 路由与权限
→ Pytest
→ 生成前端 OpenAPI 客户端
→ React 页面与 Playwright 测试
```

### 数据库迁移

修改 SQLModel 数据模型后创建并执行迁移：

```powershell
uv --directory backend run alembic revision --autogenerate -m "add courses"
bun run db:migrate
```

迁移文件位于 `backend/app/alembic/versions/`，应与对应业务代码一起提交。不要在共享环境直接修改数据库结构。

### 前端 API 客户端

后端 OpenAPI 接口发生变化后，重新生成前端客户端：

```powershell
bash scripts/generate-client.sh
```

生成结果位于 `frontend/src/client/`，不要手工修改生成文件。

### 测试与代码质量

提交前执行：

```powershell
bun run lint:backend
uv --directory backend run mypy app
bun run lint
bun run build
bun run test:backend
bun run test:frontend
docker compose config --quiet
```

测试职责：

- 后端 Pytest 覆盖领域规则、权限、API、数据库和异常处理。
- Playwright 覆盖教师备课、课堂控制、学生响应和课后复盘等关键路径。
- AI 能力需要增加固定数据集、引用正确性、降级处理和输出约束测试。

### Git 工作流

从 `main` 创建功能分支：

```powershell
git switch main
git pull
git switch -c feat/course-management
```

提交信息使用 Conventional Commits，例如：

```text
feat(classroom): add teacher session controls
fix(assessment): preserve rubric scores
```

合并请求需要包含关联需求、测试结果、数据库迁移说明、环境变量变化，以及前端页面截图。

## 部署实施

### 环境规划

至少维护 staging 和 production 两套隔离环境：

| 环境 | 前端 | API |
| --- | --- | --- |
| Staging | `dashboard.staging.example.com` | `api.staging.example.com` |
| Production | `dashboard.example.com` | `api.example.com` |

推荐部署拓扑：

```text
公网 80/443
→ Traefik（HTTPS 与路由）
→ React/Nginx 前端
→ FastAPI 后端
→ PostgreSQL
```

生产环境不应将 PostgreSQL 端口暴露到公网。Adminer 建议关闭，或增加 VPN、IP 白名单和独立身份认证。

### 服务器准备

服务器使用 Linux、Docker Engine 和 Docker Compose。首次部署创建目录和 Traefik 公共网络：

```bash
sudo mkdir -p /opt/hebo /opt/traefik
docker network create traefik-public
```

配置以下 DNS 记录指向服务器 IP：

```text
dashboard.example.com
api.example.com
traefik.example.com
```

### 启动公共 Traefik

将 `compose.traefik.yml` 放入 `/opt/traefik/`，设置管理凭据、域名和 Let's Encrypt 邮箱：

```bash
cd /opt/traefik

export USERNAME=admin
export HASHED_PASSWORD="$(openssl passwd -apr1 'replace-with-strong-password')"
export DOMAIN=example.com
export EMAIL=ops@example.com

docker compose -f compose.traefik.yml up -d
```

同一台服务器只需要一套公共 Traefik，staging 和 production 通过不同域名与 Compose project name 共用它。

### 生产环境变量

在 `/opt/hebo/.env` 中配置生产参数。文件必须保留在服务器或密钥管理系统中，不得提交到 Git：

```dotenv
PROJECT_NAME="高校多角色教学智能体平台"
ENVIRONMENT=production
DOMAIN=example.com
STACK_NAME=hebo-production
FRONTEND_HOST=https://dashboard.example.com
BACKEND_CORS_ORIGINS=https://dashboard.example.com

SECRET_KEY=<random-secret>
FIRST_SUPERUSER=admin@example.com
FIRST_SUPERUSER_PASSWORD=<strong-password>

POSTGRES_SERVER=db
POSTGRES_PORT=5432
POSTGRES_DB=app
POSTGRES_USER=postgres
POSTGRES_PASSWORD=<strong-password>

DOCKER_IMAGE_BACKEND=hebo-backend
DOCKER_IMAGE_FRONTEND=hebo-frontend
```

使用随机值设置 `SECRET_KEY` 和密码：

```bash
python -c "import secrets; print(secrets.token_urlsafe(32))"
chmod 600 /opt/hebo/.env
```

SMTP、Sentry、模型供应商、LangSmith 和检索服务参数按实际环境补充。

### 手动部署

首次部署可以克隆仓库，后续部署拉取 `main`：

```bash
cd /opt/hebo
git pull origin main

docker compose -f compose.yml \
  --project-name hebo-production \
  build

docker compose -f compose.yml \
  --project-name hebo-production \
  up -d

docker compose -f compose.yml \
  --project-name hebo-production \
  ps
```

生产部署必须显式指定 `-f compose.yml`，避免加载仅供本地开发使用的 `compose.override.yml`。启动时 `prestart` 服务会等待数据库、执行 Alembic 迁移并创建初始管理员。

### 上线验证

```bash
curl -f https://api.example.com/api/v1/utils/health-check/
curl -f https://dashboard.example.com/
docker compose -f compose.yml -p hebo-production logs --tail=100 backend
```

同时检查登录、权限、数据库迁移、文件上传、邮件、AI 降级和关键课堂流程。

### 数据库备份

每次生产部署前执行：

```bash
docker compose -f compose.yml -p hebo-production exec -T db \
  sh -c 'pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB"' \
  > "backup-$(date +%Y%m%d-%H%M%S).sql"
```

数据库备份应上传到服务器之外的对象存储，并定期执行恢复演练。

### GitHub Actions 部署

仓库已有 staging 和 production 部署工作流：

- staging：推送到主分支后部署到带 `staging` 标签的自托管 Runner。
- production：发布 GitHub Release 后部署到带 `production` 标签的自托管 Runner。

启用前必须完成以下调整：

1. 将工作流监听分支从 `master` 修改为当前使用的 `main`。
2. 在 GitHub Environments 中创建 `staging` 和 `production`。
3. 配置域名、数据库、管理员、SMTP、Sentry 和密钥等 Environment Secrets。
4. 在工作流中使用 Secrets 生成权限为 `600` 的 `.env`，当前 Compose 服务明确依赖该文件。
5. 将 GitHub Actions 的 Bun 和 uv 版本与本仓库锁定版本保持一致。
6. 为 production 环境启用人工审批和分支保护。

建议后续将后端和前端镜像推送到私有镜像仓库，并使用 Git SHA 作为不可变 `TAG`。这样生产回滚只需要切换到上一镜像标签，而不必在服务器重新构建。

### 回滚策略

简单部署阶段可以回退 Git 提交后重新构建：

```bash
git checkout <previous-release-tag>
docker compose -f compose.yml -p hebo-production up -d --build
```

数据库迁移必须优先采用向后兼容方式。涉及删列、重命名或数据转换时，使用“先扩展、再迁移数据、最后清理”的多版本发布流程，避免应用回滚后无法读取数据库。

更完整的模板说明参见 [development.md](development.md) 和 [deployment.md](deployment.md)。其中仍有上游模板的旧端口和 `master` 分支描述，HeBo 的实际命令、端口和分支以本 README 为准。

## 产品文档

- [产品需求文档](docs/高校多角色教学智能体产品需求文档_PRD.md)
- [产品优化方案](docs/高校多角色教学智能体产品优化方案.md)
- [平台原型设计文档](docs/高校多角色教学智能体平台原型设计文档.md)
- [研发实施技术文档](docs/高校多角色教学智能体研发实施技术文档.md)
- [二次开发实施计划](docs/高校多角色教学智能体二次开发计划.md)

## 上游模板

初始化版本来自上游提交 `4cd0d9e51aebd1af6f82d91ad0df4c9e41f4dea2`。同步策略和升级步骤见 [docs/upstream-template.md](docs/upstream-template.md)。

## License

基础模板采用 MIT License，详见 [LICENSE](LICENSE)。HeBo 新增业务代码的授权方式在正式发布前另行确认。
