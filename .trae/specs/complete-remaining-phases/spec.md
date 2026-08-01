# 一次性完成 Phase 3-7 剩余开发 Spec

## Why
当前 HeBo 已完成 Phase 1（骨架）、Phase 2.5（个人知识库+图索引 RAG），但 Phase 2/3/4/5/6/7 大量占位代码与 mock 数据：
- 5 个 LangGraph Agent 全缺（exercise/guide/lab/lecture/assessment/qa），所有 AI 生成端点仅返回 `JobOut(status="pending")`
- WebSocket 0 实现，课中"实时"全是 REST 轮询 + 前端本地 state 模拟
- Judge0 集成缺失，沙箱退化为本地 subprocess
- 素材解析链路缺失，`/courses/{id}/materials/upload` 上传后直接置 `ready`
- 前端 6+ 页面 mock-driven，管理端 M1/M2/M3 整个缺失
- 学习画像、教师课程/实验/学生管理、设置等导航项点击落到 404

需一次性补齐这些剩余部分，使产品从"骨架可跑通"升级到"端到端可用"。

## What Changes

### 后端 Agent（LangGraph）— 全部新建
- 新建 `backend/app/agents/qa_graph.py`：替换 chat.py 的 mock 回复，走真实 LLM + 双库向量检索 + 苏格拉底模式
- 新建 `backend/app/agents/exercise_graph.py`：AI 出题工作流（素材检索→批量生成→重复检测→答案解析→保存草稿）
- 新建 `backend/app/agents/guide_graph.py`：学习路径生成（查 MasteryRecord→规划节点→写 LearningPath）
- 新建 `backend/app/agents/lab_graph.py`：实验生成（说明+模板+测试用例+安全检查）
- 新建 `backend/app/agents/lecture_graph.py`：讲义生成工作流
- 新建 `backend/app/agents/assessment_graph.py`：学情评估+干预建议

### 后端服务
- 新建 `backend/app/services/rag.py`：统一 RAG 检索（课程库 pgvector + 个人库 + 关键词混合重排），从 chat.py 抽出
- 新建 `backend/app/services/judge0.py`：Judge0 REST 封装（mock 模式保留作降级）
- 新建 `backend/app/services/material_parser.py`：素材解析+分块+向量化
- 新建 `backend/app/services/classroom_ws.py`：Socket.io ASGI 服务端 + 房间 + Redis Pub/Sub

### 后端 Worker
- 新建 `backend/app/workers/parsing.py`：素材解析 RQ 任务
- 新建 `backend/app/workers/generation.py`：AI 生成 RQ 任务（讲义/题目/实验）
- 新建 `backend/app/workers/cleanup.py`：沙箱超时定时回收

### 后端 API 改造
- `students.py` `POST /students/exercises/generate`：替换占位，调 exercise_graph
- `students.py` `POST /students/me/learning-path/generate`：替换占位，调 guide_graph
- `teachers.py` `POST /courses/{id}/materials/upload`：上传后入队 parsing worker（不再直接置 ready）
- `teachers.py` `POST /courses/{id}/materials/{id}/reparse`：入队解析
- `teachers.py` `POST /courses/{id}/{lecture,exercise,lab}-generations`：替换占位，入队 generation worker
- `teachers.py` `POST /classes/{id}/assessment`：替换占位，调 assessment_graph
- `teachers.py` `GET /jobs/{id}`：接真实任务表（DB Job 表 + RQ 状态）
- `chat.py` `POST /chat/stream`：接 qa_graph 真实 LLM 流式
- `sandbox.py`：调用 judge0.py（保留 mock 模式作降级）
- `main.py`：挂载 Socket.io ASGI app
- `classroom.py`：与 Socket.io 联动（发题/收题/翻页时同步广播 WS 事件）

### 后端 WebSocket 事件（11 类）
- `slide_change`（教师→全体）：翻页同步
- `activity_new`（教师→全体）：发题/投票
- `activity_close`（教师→全体）：收题+结果
- `activity_submit`（学生→教师）：提交答案
- `stats_update`（服务端→教师）：实时统计
- `danmaku_send` / `danmaku_new`：弹幕双向
- `hand_raise` / `hand_lower`：举手
- `teacher_reply`：教师回复指定学生
- `attendee_update`：在线人数

### 后端测试
- `tests/test_exercise_generation.py`
- `tests/test_learning_path.py`
- `tests/test_lecture_generation.py`
- `tests/test_assessment.py`
- `tests/test_qa_graph.py`
- `tests/test_lab_generation.py`
- `tests/test_judge0.py`
- `tests/test_classroom_ws.py`
- `tests/test_material_parsing.py`

### 前端 — 接入真实 API 替换 mock
- `lib/socket.ts`：Socket.io-client 单例 + 鉴权 + 自动重连
- `lib/api.ts`：补全 jobs、generate、learning-path、assessment 客户端
- `pages/student/Workspace.tsx`：接 `/chat/stream` SSE + 学习路径真实 API
- `pages/student/Classroom.tsx`：接 Socket.io（订阅 slide_change/activity_new/danmaku_new）
- `pages/student/Lab.tsx`：接真实 `/sandbox/*`
- `pages/teacher/Workspace.tsx`：接 `/chat/stream` SSE
- `pages/teacher/Classroom.tsx`：接 Socket.io（emit slide_change/activity_new/teacher_reply）
- `pages/teacher/Materials.tsx`：接真实上传 + 片段审核 + 解析状态轮询
- `pages/teacher/Exercises.tsx`：接 `/courses/{id}/exercise-generations` + `/jobs/{id}` 轮询
- `pages/teacher/Analytics.tsx`：接 `/classes/{id}/mastery` + `/risk-students` 替换 mock

### 前端 — 新增缺失页面
- `pages/student/Profile.tsx`（学习画像：掌握度雷达图+错题分布+AI建议）→ `/student/profile`
- `pages/teacher/Courses.tsx` → `/teacher/courses`
- `pages/teacher/Labs.tsx`（实验管理）→ `/teacher/labs`
- `pages/teacher/Students.tsx`（学生管理）→ `/teacher/students`
- `pages/common/Settings.tsx` → `/student/settings` & `/teacher/settings`
- `pages/admin/AdminLayout.tsx` + `RequireRole` 升级支持 admin
- `pages/admin/AdminUsers.tsx`（M1 用户/课程/班级管理，Excel 导入）
- `pages/admin/AdminModels.tsx`（M2 模型配置）
- `pages/admin/AdminSandbox.tsx`（M2 沙箱配置）
- `pages/admin/AdminMonitoring.tsx`（M3 运行监控）

### 后端 Admin 增强
- `POST /admin/users/import`：支持 Excel（.xlsx）
- 模型/沙箱配置持久化到 DB settings 表（新增 `SystemSetting` 模型）

### 前端 E2E
- 新增 `frontend/tests/` + Playwright 配置
- 覆盖关键流程：登录→备课→上课→互动→结束→学情

## Impact
- **Affected specs**: 全部 Phase 2-7 模块（auth、students、teachers、chat、classroom、sandbox、kb、admin）
- **Affected code**:
  - 后端新建 6 个 agent、4 个 service、3 个 worker、9 个测试文件
  - 后端改造 7 个 api 文件、main.py、init_db.py
  - 前端新建 11 个页面组件、lib/socket.ts、tests/ 目录
  - 前端改造 7 个现有页面，App.tsx 加 admin 路由分支
  - docker-compose.yml 验证 Redis + Socket.io 路由
  - 数据库新增 Job、SystemSetting 表
- **BREAKING**: `chat.py` 的 mock 回复常量 `_STUDENT_REPLIES` / `_TEACHER_REPLIES` 删除；`/courses/{id}/materials/upload` 行为变更（不再直接 ready）

## ADDED Requirements

### Requirement: LangGraph Agent 工作流
系统 SHALL 提供 6 个 LangGraph 工作流：qa_graph、exercise_graph、guide_graph、lab_graph、lecture_graph、assessment_graph，覆盖 AI 问答、出题、学习路径、实验生成、讲义生成、学情评估。

#### Scenario: 教师生成 BST 选择题
- WHEN 教师在 T4 题库页点"AI 出题"，输入"BST 基础 5 道选择题"
- THEN 后端入队 generation worker → 调 exercise_graph → 生成 5 道 draft Exercise → 写 DB → /jobs/{id} 返回 succeeded
- AND 教师前端轮询到 succeeded 后刷新列表

#### Scenario: 学生提问获得引用回答
- WHEN 学生在 S2 工作台发"BST 是什么"
- THEN 后端调 qa_graph → 双库检索（课程素材 + 个人知识库）→ LLM 流式输出带 [来源·页码] 引用 → SSE 推送

### Requirement: 课堂 WebSocket 实时通信
系统 SHALL 基于 Socket.io + Redis Pub/Sub 提供 11 类实时事件，覆盖课堂控制台（T6）与学生参与页（S5）的同步、互动、弹幕、举手、统计。

#### Scenario: 教师发题学生实时作答
- WHEN 教师在 T6 点"发选择题"
- THEN 服务端广播 `activity_new` → S5 学生端弹出答题页
- AND 学生提交 → emit `activity_submit` → 教师端订阅 `stats_update` 实时柱状图更新

#### Scenario: 课件翻页同步
- WHEN 教师在 T6 翻页
- THEN 服务端广播 `slide_change {slide_index}` → 全体学生端 S5 课件区同步切换

### Requirement: Judge0 判题集成
系统 SHALL 通过 `services/judge0.py` 调用 Judge0 REST API 提交代码并获取结果，保留本地 subprocess 作为降级。

#### Scenario: 学生提交实验代码
- WHEN 学生在 S3 点"提交"
- THEN 后端调 judge0.submit → 等待结果 → 跑隐藏测试用例 → 写 SandboxSession.score + feedback
- AND Judge0 不可用时降级到本地 subprocess

### Requirement: 素材解析异步链路
系统 SHALL 在素材上传后入队 `parsing` worker，完成分块+向量化+HNSW 索引，状态流转 `parsing → parsed`。

#### Scenario: 上传 PDF 素材
- WHEN 教师在 T3 上传 `教材.pdf`
- THEN Material 入库 status=parsing → RQ worker 调 material_parser → 分块 + embedding → MaterialChunk 入库 → status=parsed
- AND /materials/{id}/chunks 返回非空片段列表

### Requirement: 管理端前端
系统 SHALL 提供 `/admin/*` 路由，包含用户管理、课程/班级管理、模型配置、沙箱配置、运行监控 5 个页面。

#### Scenario: 管理员导入学生 Excel
- WHEN admin 在 M1 上传 `.xlsx` 学生名单
- THEN 后端解析 → 批量创建 User（role=student） → 返回成功条数
- AND 前端显示"导入 N 条"

### Requirement: 学习画像页
系统 SHALL 在 `/student/profile` 提供掌握度雷达图、错题分布、AI 建议。

#### Scenario: 学生查看画像
- WHEN 学生访问 /student/profile
- THEN 前端调 `/students/me/mastery` → 渲染 ECharts 雷达图 + 错题知识点柱状图 + AI 建议卡片

## MODIFIED Requirements

### Requirement: AI 对话流式
[原] chat.py 用 mock 字符串回复
[新] chat.py 调 qa_graph，走真实 LLM 流式 + 双库 RAG 检索 + 苏格拉底模式 + 引用校验

### Requirement: 素材上传
[原] teachers.py 上传后直接置 status=ready
[新] teachers.py 上传后入队 parsing worker，状态流转 parsing → parsed

### Requirement: 任务查询
[原] /jobs/{id} 固定返回 succeeded
[新] /jobs/{id} 查真实 DB Job 表 + RQ 状态，返回 pending/running/succeeded/failed

## REMOVED Requirements

### Requirement: chat.py mock 回复常量
**Reason**: qa_graph 上线后不再需要
**Migration**: 删除 `_STUDENT_REPLIES`、`_TEACHER_REPLIES`，chat.py 改调 qa_graph

### Requirement: 素材直接置 ready
**Reason**: 需要走异步解析链路
**Migration**: teachers.py 上传后 status=parsing + 入队
