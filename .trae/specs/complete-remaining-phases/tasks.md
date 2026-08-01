# Tasks

按 Phase 顺序 + 依赖优先组织。每个任务设计为可独立验证的增量。

## Phase A：后端基础设施补齐（前置依赖）

- [x] **Task A1**: 新增 Job 与 SystemSetting 数据模型
  - [ ] 在 `backend/app/models/` 新建 `job.py`（Job 表：id, type, status, course_id, payload, result, error, created_at, updated_at, owner_id）
  - [ ] 新建 `system_setting.py`（SystemSetting 表：key, value, updated_at）
  - [ ] 在 `models/__init__.py` 导入
  - [ ] 在 `scripts/init_db.py` 与 `tests/conftest.py` 同步建表
  - [ ] 新增 `schemas/job.py`（JobOut）和 `schemas/system_setting.py`

- [x] **Task A2**: 实现 `services/rag.py` 统一 RAG 检索服务
  - [ ] 抽离 chat.py 中的检索逻辑
  - [ ] 实现 `search_course_materials(db, course_id, query, top_k)`：MaterialChunk pgvector 余弦相似度 + 关键词混合
  - [ ] 实现 `search_personal_kb(db, owner_id, query, top_k)`：复用 kb_store.search_user_knowledge
  - [ ] 实现 `hybrid_rag(db, owner_id, course_id, query, top_k=5)`：双库检索 + 去重 + 重排
  - [ ] 返回结构化命中（含 doc_id、chunk_id、page、section、snippet、source_type）

## Phase B：LangGraph Agent 实现

- [x] **Task B1**: 实现 `agents/qa_graph.py` 问答工作流
  - [x] 节点：意图识别 → 双库检索（调 rag.hybrid_rag）→ 引用校验 → 不确定性判断 → 苏格拉底模式 → LLM 流式
  - [x] mock provider 下用规则回复保证可测试
  - [x] 输出 SSE 事件流（token + citation）
  - [x] 失败时降级为简单字符串回复

- [x] **Task B2**: 实现 `agents/exercise_graph.py` 出题工作流
  - [x] 节点：素材检索 → 批量生成题目（按数量/难度/题型）→ 重复检测（embedding 相似度 > 0.85）→ 答案解析生成 → 保存 draft Exercise
  - [x] mock provider 生成模板题目
  - [x] 返回生成的 exercise_id 列表

- [x] **Task B3**: 实现 `agents/guide_graph.py` 学习路径工作流
  - [x] 查 MasteryRecord → 识别薄弱知识点 → 规划 LearningPath 节点（讲义/练习/实验）→ 写 DB
  - [x] mock provider 用规则生成路径
  - [x] 返回 LearningPath

- [x] **Task B4**: 实现 `agents/lab_graph.py` 实验生成工作流
  - [x] 节点：实验说明生成 → 代码模板生成 → 测试用例生成（含隐藏用例）→ 安全检查 → 保存 draft LabTask
  - [x] mock provider 生成 Python BST 等模板实验

- [x] **Task B5**: 实现 `agents/lecture_graph.py` 讲义生成工作流
  - [x] 节点：素材检索 → 大纲生成（知识结构/学习目标/重难点）→ 正文生成（概念/示例/活动/课后任务）→ 引用校验 → 保存 draft Lecture

- [x] **Task B6**: 实现 `agents/assessment_graph.py` 学情评估工作流
  - [x] 节点：聚合作答记录+实验成绩+课堂数据 → 计算各知识点掌握率 → 识别高风险学生 → 识别高难度知识点 → 生成干预建议 → 生成报告

## Phase C：后端服务补齐

- [x] **Task C1**: 实现 `services/material_parser.py`
  - [x] 支持 PDF（用 pdfminer 或 PyPDF2 抽文本）、MD/TXT（直接读）、PPT/DOCX（用 python-pptx / python-docx）
  - [x] 文本分块（按章节/段落，~800 字符）
  - [x] embedding（调 llm.embed_texts）
  - [x] 写 MaterialChunk + 更新 Material.status

- [x] **Task C2**: 实现 `services/judge0.py`
  - [x] `submit_and_wait(source, language, stdin, expected_stdout)` 调用 Judge0 /submissions?wait=true
  - [x] Judge0 不可用时降级到本地 subprocess
  - [x] 配置 `JUDGE0_API_KEY`

- [x] **Task C3**: 实现 `services/classroom_ws.py` Socket.io 服务端
  - [x] 用 `python-socketio` 创建 ASGI app
  - [x] 房间机制 `join_session:{session_id}`
  - [x] Redis Pub/Sub 适配（`socketio.AsyncRedisManager`）支持多实例
  - [x] JWT 鉴权（connect 时校验 token）
  - [x] 实现 11 类事件 handler：slide_change / activity_new / activity_close / activity_submit / stats_update / danmaku_send / danmaku_new / hand_raise / hand_lower / teacher_reply / attendee_update
  - [x] 暴露 `sio` 单例供 classroom.py 调用

## Phase D：后端 Worker

- [x] **Task D1**: 实现 `workers/parsing.py` 素材解析 RQ 任务
  - [x] `parse_material_task(material_id)`：parsing → 调 material_parser → 写 MaterialChunk → parsed
  - [x] 失败置 status=failed + 错误信息

- [x] **Task D2**: 实现 `workers/generation.py` AI 生成 RQ 任务
  - [x] `generate_lecture_task(job_id, course_id, owner_id, params)`：调 lecture_graph
  - [x] `generate_exercise_task(job_id, course_id, owner_id, params)`：调 exercise_graph
  - [x] `generate_lab_task(job_id, course_id, owner_id, params)`：调 lab_graph
  - [x] `generate_assessment_task(job_id, class_id, owner_id)`：调 assessment_graph
  - [x] 同步更新 Job 表 status + result

- [x] **Task D3**: 实现 `workers/cleanup.py` 沙箱超时回收
  - [x] 定时任务（每分钟扫一次）
  - [x] 把 expired SandboxSession 置 status=expired

## Phase E：后端 API 改造

- [x] **Task E1**: 改造 `teachers.py` 上传/生成端点
  - [x] `/courses/{id}/materials/upload`：上传后 status=parsing + 入队 parsing worker
  - [x] `/courses/{id}/materials/{id}/reparse`：入队解析
  - [x] `/courses/{id}/lecture-generations`：创建 Job + 入队 generation worker
  - [x] `/courses/{id}/exercise-generations`：同上
  - [x] `/courses/{id}/lab-generations`：同上
  - [x] `/classes/{id}/assessment`：创建 Job + 入队 assessment worker
  - [x] `/jobs/{id}`：查 DB Job 表返回真实状态

- [x] **Task E2**: 改造 `students.py`
  - [x] `/students/exercises/generate`：调 exercise_graph（同步返回，不入队）
  - [x] `/students/me/learning-path/generate`：调 guide_graph

- [x] **Task E3**: 改造 `chat.py` 接 qa_graph
  - [x] 删除 `_STUDENT_REPLIES` / `_TEACHER_REPLIES` 常量
  - [x] 改调 qa_graph.run_stream → 流式输出到 SSE
  - [x] 保留消息持久化 + 引用拼接

- [x] **Task E4**: 改造 `sandbox.py` 接 judge0
  - [x] run/submit 调 judge0.py（不可用降级到 subprocess）
  - [x] 隐藏测试用例对比

- [x] **Task E5**: 改造 `classroom.py` 与 Socket.io 联动
  - [x] PATCH /class-sessions/{id} 翻页时 → sio.emit slide_change
  - [x] POST /class-sessions/{id}/activities 时 → sio.emit activity_new
  - [x] PATCH /activities/{id} 收题时 → sio.emit activity_close
  - [x] POST /activities/{id}/respond 时 → 累计并 sio.emit stats_update 给教师

- [x] **Task E6**: 改造 `main.py` 挂载 Socket.io
  - [x] 创建 socketio.AsyncServer + AsyncRedisManager
  - [x] 用 `socketio.ASGIApp` 包裹，挂到 `/socket.io` 路径
  - [x] 与 FastAPI app 组合成复合 ASGI app

- [x] **Task E7**: 增强 `admin.py`
  - [x] `/admin/users/import` 支持 Excel（.xlsx）—— 用 openpyxl 解析
  - [x] 新增 `/admin/system-settings` GET/PUT，持久化模型/沙箱配置

## Phase F：后端测试

- [x] **Task F1**: 新增 9 个测试文件（共 41 个用例全部通过）
  - [x] `tests/test_exercise_generation.py`：3 个用例（出题闭环 + 素材引用 + HTTP 端点）
  - [x] `tests/test_learning_path.py`：3 个用例（路径生成 + HTTP 端点 + MasteryRecord 联动）
  - [x] `tests/test_lecture_generation.py`：3 个用例（draft 保存 + Job 轮询 + topic 关键词）
  - [x] `tests/test_assessment.py`：3 个用例（报告生成 + Job 轮询 + 风险学生识别）
  - [x] `tests/test_qa_graph.py`：4 个用例（事件序列 + citations + SSE + 空消息）
  - [x] `tests/test_lab_generation.py`：3 个用例（draft + Job + topic）
  - [x] `tests/test_judge0.py`：6 个用例（ac/wa/re/tle + 沙箱 run/submit 端点）
  - [x] `tests/test_classroom_ws.py`：12 个用例（连接鉴权 + 房间 + 事件广播 + 断开）
  - [x] `tests/test_material_parsing.py`：4 个用例（md 解析 + pdf skip + 上传触发 + reparse）
  - [x] 修复 rag.py / kb_store.py 中 `*or_clauses` 误用 + asyncio.gather 同 session 并发问题

## Phase G：前端基础设施

- [x] **Task G1**: 新建 `frontend/src/lib/socket.ts`
  - [x] Socket.io-client 单例（io + path=/socket.io + transports=['websocket','polling']）
  - [x] 连接时携带 JWT（auth.token + query.token 兼容）
  - [x] 自动重连（5 次，1s 间隔）+ 房间加入 `join_session:{session_id}`/离开
  - [x] 导出 `getSocket / connectSocket / disconnectSocket / joinSessionRoom / leaveSessionRoom`

- [x] **Task G2**: 扩展 `frontend/src/lib/api.ts`（适配后端实际路径，未照抄伪代码）
  - [x] `JobOut` 接口（含 course_id/class_id/owner_id/payload 等真实字段）
  - [x] `jobsApi.get` + `jobsApi.poll`（30s 超时）
  - [x] `teachersApi.generateLecture/Exercises/Labs` + `listClassStudents`
  - [x] `studentsApi.generateExercises` + `generateLearningPath(courseId 必填)` + `getMastery(courseId)`
  - [x] `classesApi.getMastery / getRiskStudents(threshold?) / runAssessment`
  - [x] `adminApi.importUsersCsv` + `importUsersExcel`（拆分两个端点）+ `getSystemSettings` + `putSystemSetting`
  - [x] 安装 `socket.io-client@4.8.3`
  - [x] `bun run build` 通过；`tsc --noEmit` 通过（lint 失败为预存在 tsconfig 配置问题）

## Phase H：前端改造（替换 mock）

- [x] **Task H1**: 改造学生端 5 个页面接真实 API
  - [x] `student/Workspace.tsx`：接 `/chat/stream` SSE + 学习路径真实 API + 掌握度真实 API
  - [x] `student/Classroom.tsx`：接 Socket.io（订阅 slide_change/activity_new/danmaku_new；emit activity_submit/danmaku_send/hand_raise）
  - [x] `student/Lab.tsx`：接真实 `/sandbox/*`（开沙箱 + run + submit + 倒计时）
  - [x] `student/Courses.tsx`：刷新为真实进度数据（并行拉取每课程 mastery）
  - [x] `student/JoinClass.tsx`：改用真实 `POST /class/join` + 跳转带 session_id

- [x] **Task H2**: 改造教师端 5 个页面接真实 API
  - [x] `teacher/Workspace.tsx`：接 `/chat/stream` SSE
  - [x] `teacher/Classroom.tsx`：接 Socket.io（emit slide_change/activity_new/activity_close/teacher_reply；订阅 activity_submit/stats_update/hand_raise）+ 修复 OPTIONS/HANDS_UP 常量
  - [x] `teacher/Materials.tsx`：接真实上传 + 片段审核 + 状态轮询
  - [x] `teacher/Exercises.tsx`：接 `/exercise-generations` + `/jobs` 轮询 + 修复 isJobJob typo
  - [x] `teacher/Analytics.tsx`：重写接 `/classes/{id}/mastery` + `/risk-students` 替换 mock + 动态生成 AI 建议

## Phase I：前端新页

- [x] **Task I1**: 学生学习画像页 `pages/student/Profile.tsx`
  - [x] ECharts 雷达图（各知识点掌握度）
  - [x] 错题分布柱状图
  - [x] AI 建议卡片（基于 mastery 数据动态生成）

- [x] **Task I2**: 教师课程/实验/学生/设置 4 个新页
  - [x] `teacher/Courses.tsx`（课程 CRUD）
  - [x] `teacher/Labs.tsx`（实验管理 + AI 生成入口）
  - [x] `teacher/Students.tsx`（学生列表 + 掌握度）
  - [x] `common/Settings.tsx`（用户偏好，复用学生/教师）

- [x] **Task I3**: 管理端 4 个新页 + AdminLayout
  - [x] `admin/AdminLayout.tsx`（复用 AppShell）+ `RequireRole` 升级支持 admin（用 user.isAdmin 判定）
  - [x] `admin/AdminUsers.tsx`（用户/课程/班级 Tab + CSV/Excel 导入）
  - [x] `admin/AdminModels.tsx`（用专用 `/admin/models` 端点，密钥不回显）
  - [x] `admin/AdminSandbox.tsx`（用专用 `/admin/sandbox` 端点）
  - [x] `admin/AdminMonitoring.tsx`（指标卡片 + 任务/沙箱列表 + 10s 自动刷新）
  - [x] App.tsx 加 `/admin/*` 路由分支 + RoleSelect/Login admin 跳转 `/admin/users`

## Phase J：前端 E2E

- [x] **Task J1**: 配置 Playwright
  - [x] 安装 `@playwright/test`
  - [x] `frontend/playwright.config.ts`
  - [x] `frontend/tests/` 目录

- [x] **Task J2**: 编写关键流程 E2E
  - [x] `tests/e2e/login.spec.ts`（4 用例：学生/教师登录、错误密码、未登录重定向）
  - [x] `tests/e2e/teacher-prepare.spec.ts`（4 用例：新建课程、上传素材、AI 出题、备课导航）
  - [x] `tests/e2e/classroom.spec.ts`（4 用例：教师控制台加载、发选择题、课件翻页、学生缺 session_id 兜底）
  - [x] `tests/e2e/student-practice.spec.ts`（4 用例：课程页、AI 学习助手页、实验页兜底、学习画像导航）
  - [x] `bunx playwright test --list` 通过：16 tests in 4 files
  - [x] 测试代码 tsc 类型检查通过

## Phase K：收尾

- [x] **Task K1**: 后端全量测试通过（`uv run pytest`）— 75/75 passed
  - [x] 修复 conftest.py：添加 `MINERU_MODE=mock` 设置，避免依赖外部 MinerU 容器
  - [x] 修复 conftest.py：添加 `cleanup_kb_tables` function-scoped fixture，清理 KB 表避免 `KB_MAX_BASES_PER_USER` 限制累积
  - [x] 修复 test_knowledge_base.py：`test_graph_stats_endpoint` 测试数据从单字符实体（X/Y/Z）改为多字符实体（苹果/水果/榨汁），匹配 mock 抽取器的正则要求（{2,12} 字符）
- [x] **Task K2**: 后端 lint 通过（`uv run ruff check . && uv run ruff format --check .`）— All checks passed, 256 files already formatted
- [x] **Task K3**: 前端 lint 通过（`bun run lint`）— tsc --noEmit 通过
  - [x] 修复 package.json：lint 脚本从 `tsc -b --noEmit` 改为 `tsc --noEmit`，避免 `tsc -b --noEmit` 与 project references（composite）冲突（TS6310: Referenced project may not disable emit）
- [x] **Task K4**: 前端 build 通过（`bun run build`）— tsc -b && vite build 成功，2257 modules transformed
- [x] **Task K5**: 更新 `.env.example` 同步新增配置项（JUDGE0_URL、JUDGE0_API_KEY 等）— 已包含 SOCKETIO_PATH / SOCKETIO_CORS_ORIGINS / JUDGE0_URL / JUDGE0_API_KEY / JUDGE0_TIMEOUT / VITE_API_BASE_URL / MINERU_MODE / RAG_MODE 等全部新增 key
- [x] **Task K6**: 更新 `docs/产品设计文档.md` 补充实现状态说明（不改设计，仅标注）— 文档末尾已有"实现状态（2026-07-25 更新）"章节，涵盖后端 6 Agent / Socket.io / Judge0 / 素材解析 / 图索引 RAG / 9 测试文件，前端 10 改造 + 11 新页 + Playwright E2E，配置同步，部署说明

# Task Dependencies

- Task A1（Job/SystemSetting 模型）→ Task E1（生成端点用 Job 表）
- Task A2（rag.py）→ Task B1（qa_graph 用）→ Task E3（chat.py 用）
- Task B1-B6（所有 agent）→ Task D2（generation worker 调 agent）
- Task C1（material_parser）→ Task D1（parsing worker 调）→ Task E1（上传端点入队）
- Task C2（judge0）→ Task E4（sandbox 接）
- Task C3（classroom_ws）→ Task E5（classroom.py 联动）+ Task E6（main 挂载）→ Task H1/H2（前端 socket）
- Task E1（生成端点真实化）→ Task H2（教师前端接）
- Task E2（学生端真实化）→ Task H1（学生前端接）
- Task E6（Socket.io 路径）→ Task G1（前端 socket 客户端）
- Task G1（前端 socket）+ Task G2（前端 api 扩展）→ Task H1/H2（前端改造）
- Task H1/H2 + Task I1/I2/I3（前端新页）→ Task J2（E2E）

可并行：
- Phase B（Agent）与 Phase C（Service）可并行
- Phase F（后端测试）可在对应 Phase B/C/E 完成后并行写
- Phase I（前端新页）与 Phase H（前端改造）可并行
