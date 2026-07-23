# Repository Guidelines


### Agent Skills

自动识别需求，并加载对应 skill 后再执行：

| 场景 | Skill | 流程 |
|------|-------|------|
| **前端或服务端代码**（Java、数据库、API、业务规则） | `$matt` | `$grill-with-docs`（grilling + domain-modeling）→ `$to-spec`（用户再次调用）→ `$to-tickets`（用户再次调用）→ `$implement`（唯一明确的自动交接）→ `$code-review`（Standards + Spec） |
| **页面布局与样式**（Vue 组件、CSS、响应式、UI 交互） | `$ui-ux-pro-max` | 按其设计审查与实现流程执行 |

- 用户显式指定 skill 时，按用户指定优先执行。
- 用户直接指令和本 `AGENTS.md` 优先级高于 skill；冲突时按用户指令和项目规则执行，并简短说明取舍。




## Project Structure & Module Organization

This repository is a monorepo for the higher-education multi-role teaching agent platform. Keep FastAPI application code and tests in `backend/`, React application code and Playwright tests in `frontend/`, product and engineering specifications in `docs/`, and the pre-implementation static prototype in `teaching-platform/`. Treat the prototype as a workflow and visual reference rather than production source code. Shared development and deployment configuration lives at the repository root in `pyproject.toml`, `package.json`, and `compose*.yml`.

## Build, Test, and Development Commands

Run commands from the repository root unless a document says otherwise:

- `uv sync` installs the Python workspace and backend development dependencies.
- `bun install` installs the frontend workspace dependencies.
- `bun run stack:up` starts the local PostgreSQL, backend, frontend, Adminer, Mailcatcher, and Traefik stack.
- `bun run stack:down` stops the local Compose stack without deleting database data.
- `bun run dev` starts the frontend Vite development server.
- `bun run dev:backend` starts FastAPI locally after PostgreSQL is available.
- `bun run build` type-checks and builds the frontend.
- `bun run lint` runs the frontend Biome checks.
- `bun run lint:backend` runs Ruff against the backend.
- `bun run test:backend` runs the backend Pytest suite; it requires the test database configuration.
- `bun run test:frontend` runs Playwright in its Compose test image and starts its required dependencies.
- `docker compose config` validates the merged Compose configuration.

## Coding Style & Naming Conventions

Use clear, descriptive names that match the product domain: courses, course groups, students, teachers, teaching plans, classroom sessions, knowledge points, experiments, and assessments. Prefer English for code identifiers and file paths while preserving Chinese terminology in user-facing documentation. Follow Ruff for Python and Biome for TypeScript/React formatting. Keep generated OpenAPI client code in `frontend/src/client/` and do not hand-edit it.

## Testing Guidelines

Add focused backend tests for domain and API behavior and Playwright coverage for critical user workflows. Prioritize the teacher-led lifecycle described in the PRD: lesson preparation, classroom session control, real-time student responses, AI-assisted interventions, course material import, cited knowledge-base answers, experiment lifecycle, and post-class assessment. Name tests after observable behavior, for example `starts_classroom_session_from_published_plan` or `returns_citations_for_course_answer`.

## Commit & Pull Request Guidelines

Use concise Conventional Commit-style messages, such as `feat(classroom): add teacher session controls` or `fix(assessment): preserve rubric scores`. Pull requests should include a short purpose statement, linked issue or PRD section, test evidence, screenshots for UI changes, and notes for any environment or deployment changes.

## Security & Configuration Tips

The repository uses a local `.env`; never expose it in commits, logs, screenshots, or PR comments. Keep `.env.example` synchronized when configuration keys change, using placeholders only. Store production database, model provider, storage, SMTP, monitoring, and sandbox credentials in the deployment platform's secret manager.
