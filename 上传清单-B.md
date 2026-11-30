# 成员 B 上传清单

**分支**：`feature/l3-l4`　**负责**：L3 病虫害监测与防治、L4 灌溉与设施运行管理

## 一、必须上传（按顺序）

### 1. SQL 增量
- [ ] `sql/patch/patch_l3_l4.sql`（7 张表：pest_category、pest_monitor、pest_control、pesticide、irrigation_facility、irrigation_record、facility_inspect）
- [ ] `sql/02_views.sql` 中 L3／L4 的 6 个视图段（v_pest_trend、v_pest_control_effect、v_pest_high_risk_green、v_green_water_usage、v_facility_status、v_inspect_repair_cost）
- [ ] `sql/03_triggers_proc.sql` 中 L3／L4 的 2 个触发器（trg_pest_control_chem、trg_facility_fault_sync）
- [ ] DDL 注释中写明：`pesticide_id` 参与外键，不能写进 CHECK（MySQL 8 报 ERROR 3823），改由触发器保证

### 2. 查询脚本
- [ ] `sql/queries/team/q3_pest_cover.sql`（LEFT JOIN + NOT EXISTS）
- [ ] `sql/queries/member-b/qb.sql`（写法 A）
- [ ] `sql/queries/member-b/qb_alt.sql`（写法 B：LEFT JOIN … IS NULL / 标量子查询）

### 3. 图件（L3／L4）
- [ ] `figures/png/fig3-5_uc.png`、`fig3-5_l3_robust.png`、`fig3-7_uc.png`、`fig3-7_l4_robust.png`
- [ ] `figures/png/fig4-3_l3_er.png`、`fig4-4_l4_er.png`
- [ ] `figures/src/uc_l3.puml`、`uc_l4.puml`、`robust_l3.puml`、`robust_l4.puml`、`er_l3.mmd`、`er_l4.mmd`

### 4. 截图（L3／L4）
- [ ] `screenshots/02_queries/q3_pest_cover.png`、`qb_person.png`、`qb_alt.png`
- [ ] `screenshots/03_constraints/q_constraint_4.png`（唯一约束 + 药剂必填）
- [ ] `screenshots/04_procedures/`（如需补 L4 用水汇总，可自行加截）

### 5. 持久层用例
- [ ] `persist/test_persist.py` 中新增或补充至少 2 个 L3／L4 用例（如“化学防治缺药剂被拒绝”“巡检发现故障后设施状态为故障”）

### 6. 文档
- [ ] `docs/个人报告-B-城市园林绿化智慧养护系统.docx`
- [ ] `docs/ai-log.md` 第 6—9 条
- [ ] `docs/meetings/B-1_2026-10-08.md`（B 记录）

## 二、提交建议（分 5 次）

```
[L3][DDL] 监测与防治表及药剂必填触发器 [AI-9]
[L4][DDL] 灌溉设施与巡检维修表 [AI-8]
[L3][VIEW] 病虫害趋势与高风险绿地视图 [AI-8]
[L3][QUERY] 防治覆盖率两种实现对比 [AI-11]
[L4][TEST] 补充巡检触发设施状态用例
```

## 三、自查

- [ ] `patch_l3_l4.sql` 在已有 01_schema 的库上可重复执行。
- [ ] 插入化学防治但 `pesticide_id` 为 NULL 时，报 `ERROR 1644 化学防治必须指定药剂`。
- [ ] 物理防治同样不填药剂时插入成功（证明规则没有过严）。
- [ ] `(green_id, monitor_at)` 索引在监测趋势查询中被命中（EXPLAIN 不含 Table scan）。
