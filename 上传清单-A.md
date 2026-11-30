# 成员 A（组长）上传清单

**分支**：`feature/l1-l2`　**负责**：L1 绿地资源与古树名木管理、L2 养护工单与作业管理、全局件

## 一、必须上传（按顺序）

### 1. 仓库骨架
- [ ] `README.md`
- [ ] `分支与提交规范.md`
- [ ] `.github/ISSUE_TEMPLATE/任务.md`、`缺陷.md`
- [ ] `目录结构.md`

### 2. SQL（A 为基线维护人）
- [ ] `sql/01_schema.sql`（26 张表，含生成列 amount、33 个外键）
- [ ] `sql/04_init_data.sql`（10 角色 / 12 权限 / 10 用户 / 12 权限点）
- [ ] `sql/05_business_data.sql`（12 绿地、12 古树、13 工单含返工链）
- [ ] `sql/06_perf_data.sql`（5 万工单 / 10 万作业记录）
- [ ] `sql/02_views.sql` 中 L1／L2 的 7 个视图段（v_green_resource_summary、v_ancient_tree_health、v_plant_config_detail、v_order_progress、v_team_order_performance、v_material_stock_warning、v_work_hours_monthly）
- [ ] `sql/03_triggers_proc.sql` 中 L1／L2 的 4 个触发器（trg_ancient_tree_rejuv、trg_order_status_flow、trg_consume_stock_check、trg_consume_stock_deduct）与 2 个存储过程（sp_green_ledger、sp_order_overdue）
- [ ] `sql/workbench/`（Workbench 版 6 个脚本 + `00_Workbench使用说明.md`）：去掉 DELIMITER，供不用命令行的同学直接点闪电建库

### 3. 查询脚本
- [ ] `sql/queries/team/q1_green_perf.sql`（行政区验收率，3 表连接）
- [ ] `sql/queries/team/q2_team_hours.sql`（RANK + LAG 窗口函数）
- [ ] `sql/queries/member-a/qa.sql`（写法 A）
- [ ] `sql/queries/member-a/qa_alt.sql`（写法 B：相关子查询 / DENSE_RANK）

### 4. 持久层（A 主导）
- [ ] `persist/models.py`（12 张核心表映射）
- [ ] `persist/dao.py`（WorkOrderService.create_order / accept，事务边界注释）
- [ ] `persist/requirements.txt`

### 5. 图件（L1／L2）
- [ ] `figures/png/fig3-1_uc.png`、`fig3-1_l1_robust.png`、`fig3-3_uc.png`、`fig3-3_l2_robust.png`
- [ ] `figures/png/fig4-1_l1_er.png`、`fig4-2_l2_er.png`、`fig4-6_global_er.png`
- [ ] `figures/src/uc_l1.puml`、`uc_l2.puml`、`robust_l1.puml`、`robust_l2.puml`、`er_l1.mmd`、`er_l2.mmd`、`er_global.mmd`

### 6. 截图（L1／L2）
- [ ] `screenshots/01_overview/q_overview_1.png`、`q_overview_2.png`
- [ ] `screenshots/02_queries/q1_green_perf.png`、`q2_team_hours.png`、`qa_person.png`、`qa_alt.png`
- [ ] `screenshots/03_constraints/q_constraint_1.png`（CHECK + 库存触发器）、`q_constraint_3.png`（状态机 + 办结回复）
- [ ] `screenshots/04_procedures/q_proc_1.png`、`q_proc_2.png`
- [ ] `screenshots/05_explain/q_explain_before.png`、`q_explain_noindex.png`、`q_explain_reindex.png`
- [ ] `screenshots/06_tests/s_pytest.png`

### 7. 文档
- [ ] `docs/小组报告-城市园林绿化智慧养护系统.docx`
- [ ] `docs/个人报告-A-城市园林绿化智慧养护系统.docx`
- [ ] `docs/ai-log.md`（第 1—5 条由 A 填写）
- [ ] `docs/meetings/B-2_2026-10-22.md`（合并会议，A 主持）

## 二、提交建议（分 6 次）

```
[GLOBAL][DOC] 初始化仓库结构与提交规范
[L2][DDL] 建库建表与工单返工唯一约束 [AI-9]
[L1][VIEW] 绿地资源与古树健康视图 [AI-4]
[L2][TRIGGER] 状态机与库存校验扣减触发器 [AI-8]
[L2][QUERY] 行政区验收率与班组工时排名 [AI-11]
[GLOBAL][DOC] 小组报告与个人报告初稿
```

## 三、自查

- [ ] 从空库执行 `01→02→03→04→05` 一次通过，无 ERROR。
- [ ] `persist` 下 `python -m pytest -v test_persist.py` 全绿。
- [ ] 小组报告目录能在 Word 中 F9 更新，页码连续。
