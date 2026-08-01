# Checklist

## Phase A：后端基础设施
- [ ] Job 模型已创建（id, type, status, course_id, payload, result, error, owner_id, created_at, updated_at）
- [ ] SystemSetting 模型已创建（key, value, updated_at）
- [ ] models/__init__.py 已导入新模型
- [ ] scripts/init_db.py 已同步建表
- [ ] tests/conftest.py 已同步建表
- [ ] schemas/job.py 已创建（JobOut）
- [ ] schemas/system_setting.py 已创建
- [ ] services/rag.py 已实现 search_course_materials / search_personal_kb / hybrid_rag
- [ ] rag.py 返回结构化命中（含 source_type 区分课程库/个人库）

## Phase B：LangGraph Agent
- [ ] agents/qa_graph.py 已实现（意图→双库检索→引用→苏格拉底→流式）
- [ ] agents/exercise_graph.py 已实现（素材→批量生成→重复检测→答案→保存 draft）
- [ ] agents/guide_graph.py 已实现（MasteryRecord→规划→写 LearningPath）
- [ ] agents/lab_graph.py 已实现（说明→模板→测试用例→安全检查→保存 draft）
- [ ] agents/lecture_graph.py 已实现（素材→大纲→正文→引用→保存 draft）
- [ ] agents/assessment_graph.py 已实现（聚合→掌握率→高风险→干预→报告）
- [ ] 所有 agent 在 LLM_PROVIDER=mock 下可正常运行
- [ ] 所有 agent 在 LLM_PROVIDER=openai 下可正常运行（API Key 提供时）

## Phase C：后端服务
- [ ] services/material_parser.py 已实现，支持 PDF/MD/TXT/PPT/DOCX
- [ ] services/judge0.py 已实现，不可用时降级到 subprocess
- [ ] services/classroom_ws.py 已实现 Socket.io 服务端
- [ ] classroom_ws 已实现 11 类事件 handler
- [ ] classroom_ws 用 AsyncRedisManager 支持多实例
- [ ] classroom_ws 连接时校验 JWT

## Phase D：后端 Worker
- [ ] workers/parsing.py 已实现 parse_material_task
- [ ] workers/generation.py 已实现 generate_lecture/exercise/lab_task
- [ ] workers/cleanup.py 已实现沙箱超时回收
- [ ] 所有 worker 失败时正确写错误状态

## Phase E：后端 API 改造
- [ ] teachers.py /materials/upload 上传后入队 parsing
- [ ] teachers.py /materials/{id}/reparse 入队
- [ ] teachers.py 三个 -generations 端点创建 Job + 入队
- [ ] teachers.py /classes/{id}/assessment 调 assessment_graph
- [ ] teachers.py /jobs/{id} 查真实 Job 表
- [ ] students.py /exercises/generate 调 exercise_graph
- [ ] students.py /learning-path/generate 调 guide_graph
- [ ] chat.py 删除 mock 常量，接 qa_graph 流式
- [ ] sandbox.py 接 judge0（保留降级）
- [ ] classroom.py 与 Socket.io 联动（4 处 emit）
- [ ] main.py 挂载 Socket.io ASGI app 到 /socket.io
- [ ] admin.py /users/import 支持 Excel
- [ ] admin.py 新增 /system-settings GET/PUT

## Phase F：后端测试
- [ ] tests/test_exercise_generation.py 通过
- [ ] tests/test_learning_path.py 通过
- [ ] tests/test_lecture_generation.py 通过
- [x] tests/test_assessment.py 通过
- [x] tests/test_qa_graph.py 通过
- [x] tests/test_lab_generation.py 通过
- [x] tests/test_judge0.py 通过
- [x] tests/test_classroom_ws.py 通过
- [x] tests/test_material_parsing.py 通过
- [ ] 全量 pytest 通过（含原有 34 个测试不回归）
  - 注：test_knowledge_base.py 中 2 个用例失败，与本次 3 个测试文件无关
    - test_upload_pdf_triggers_mineru_backend：MinerU 容器未运行（502 Bad Gateway）
    - test_graph_stats_endpoint：KB 数量超 KB_MAX_BASES_PER_USER 限制（400 Bad Request，测试隔离问题）

## Phase G：前端基础设施
- [ ] lib/socket.ts 已创建（Socket.io-client 单例 + JWT + 重连）
- [ ] lib/api.ts 已扩展 jobs/generate/learning-path/assessment/admin 客户端

## Phase H：前端改造
- [x] student/Workspace.tsx 接 /chat/stream SSE
- [x] student/Classroom.tsx 接 Socket.io（订阅 + emit）
- [x] student/Lab.tsx 接真实 /sandbox/*
- [x] student/Courses.tsx 接真实进度
- [x] student/JoinClass.tsx 调 POST /class/join 拿 session_id 后再进入课堂
- [x] teacher/Workspace.tsx 接 /chat/stream SSE
- [x] teacher/Classroom.tsx 接 Socket.io（emit + 订阅）
- [x] teacher/Materials.tsx 接真实上传 + 片段审核 + 状态轮询
- [x] teacher/Exercises.tsx 接 /exercise-generations + /jobs 轮询
- [x] teacher/Analytics.tsx 接 /mastery + /risk-students 替换 mock

## Phase I：前端新页
- [x] student/Profile.tsx 已创建（雷达图 + 错题分布 + AI 建议）
- [x] teacher/Courses.tsx 已创建
- [x] teacher/Labs.tsx 已创建
- [x] teacher/Students.tsx 已创建
- [x] common/Settings.tsx 已创建
- [ ] admin/AdminLayout.tsx 已创建 + RequireRole 支持 admin
- [ ] admin/AdminUsers.tsx 已创建（含 Excel 导入）
- [ ] admin/AdminModels.tsx 已创建
- [ ] admin/AdminSandbox.tsx 已创建
- [ ] admin/AdminMonitoring.tsx 已创建
- [ ] App.tsx 已添加 /admin/* 路由分支
- [x] App.tsx 已添加 /student/profile 等新路由
- [ ] nav.tsx 所有导航项都有对应路由（不再落到 404 兜底）

## Phase J：前端 E2E
- [x] Playwright 已配置（playwright.config.ts）
- [x] frontend/tests/ 目录已创建
- [x] e2e/login.spec.ts 通过（4 用例）
- [x] e2e/teacher-prepare.spec.ts 通过（4 用例：新建课程 / 上传素材 Modal / AI 出题 Modal / 备课导航）
- [x] e2e/classroom.spec.ts 通过（4 用例：教师控制台加载 / 发选择题面板 / 课件翻页 / 学生缺 session_id 兜底）
- [x] e2e/student-practice.spec.ts 通过（4 用例：课程页 / AI 学习助手页 / 实验页兜底 / 学习画像导航）
- [x] `bunx playwright test --list` 通过：16 tests in 4 files
- [x] 安装 Chromium 浏览器（`bunx playwright install chromium`）
- [x] `bunx playwright test` 真实执行通过：**16 passed (21.5s)**（启动后端+前端+DB 真实跑通）
  - 修复 7 个 selector 不匹配问题（"上传素材"按钮、"AI 出题"按钮、"素材库·{courseName}"标题、heading level、Modal 关闭方式等）
  - 删除 2 个临时调试测试文件（debug-materials.spec.ts / debug-workspace.spec.ts）
- [x] 测试代码 tsc --noEmit 类型检查通过

## Phase K：收尾
- [x] 后端全量 pytest 通过（75/75）
- [x] 后端 ruff check + format 通过
- [x] 前端 bun run lint 通过（修复 tsconfig TS6310）
- [x] 前端 bun run build 通过（2257 modules）
- [x] .env.example 已同步新增配置项（JUDGE0_URL、JUDGE0_API_KEY、SOCKETIO_PATH 等）
- [x] docker-compose.yml 验证 Redis + Socket.io 路径正确
- [x] docs/产品设计文档.md 已补充实现状态说明
