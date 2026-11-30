# 成员 C 上传清单

**分支**：`feature/l5-auth`　**负责**：L5 公众服务与认建认养、账号与权限模块

## 一、必须上传（按顺序）

### 1. SQL 增量
- [ ] `sql/patch/patch_l5_auth.sql`（8 张表：adopt_apply、adopt_agreement、perform_record、public_feedback、sys_user、sys_role、sys_permission、role_permission）
- [ ] `sql/02_views.sql` 中 L5／权限的 4 个视图段（v_adopt_publicity、v_perform_progress、v_feedback_handling、v_user_login）
- [ ] `sql/03_triggers_proc.sql` 中 L5 的 3 个触发器（trg_adopt_apply_target、trg_agreement_amount、trg_feedback_reply）与 1 个存储过程（sp_adopt_publicity）
- [ ] `sql/04_init_data.sql` 中权限种子数据（10 角色 / 12 权限 / 36 条授权，密码统一 `Garden@2026` 的加盐散列）

### 2. 查询脚本
- [ ] `sql/queries/team/q5_adopt_page.sql`（ROW_NUMBER 分页 + EXISTS）
- [ ] `sql/queries/member-c/qc.sql`（写法 A）
- [ ] `sql/queries/member-c/qc_alt.sql`（写法 B：标量子查询 / LIMIT OFFSET / SUM(IF())）
- [ ] `sql/queries/member-c/p_publicity.sql`（CALL sp_adopt_publicity(5)）

### 3. 图件（L5）
- [ ] `figures/png/fig3-9_uc.png`、`fig3-9_l5_robust.png`、`fig4-5_l5_er.png`
- [ ] `figures/src/uc_l5.puml`、`robust_l5.puml`、`er_l5.mmd`

### 4. 截图（L5／权限）
- [ ] `screenshots/02_queries/q5_adopt_page.png`、`qc_person.png`、`qc_alt.png`
- [ ] `screenshots/03_constraints/q_constraint_2.png`（协议金额 + 多态对象）
- [ ] `screenshots/04_procedures/q_proc_3.png`（公示清单脱敏）

### 5. 持久层用例
- [ ] `persist/test_persist.py` 中 L5 的 3 个用例（金额超限、对象不存在、同期次重复履约）
- [ ] `persist/dao.py` 中 `AdoptService`（apply / audit / sign / perform）

### 6. 文档
- [ ] `docs/个人报告-C-城市园林绿化智慧养护系统.docx`
- [ ] `docs/ai-log.md` 第 10—12 条
- [ ] `docs/meetings/B-3_2026-11-12.md`（C 记录）
- [ ] `.github/ISSUE_TEMPLATE/缺陷.md`（C 维护）

## 二、提交建议（分 5 次）

```
[L5][DDL] 认养申请与协议多态校验 [AI-11]
[AUTH][DDL] RBAC 四表与密码加盐字段 [AI-12]
[L5][VIEW] 认养公示脱敏视图 [AI-10]
[L5][QUERY] 履约进度与金额分页两种实现 [AI-11]
[L5][TRIGGER] 协议金额与办结回复校验
```

## 三、自查

- [ ] 协议金额 9000、申请金额 5000 时被拒绝，且协议未落库。
- [ ] `target_type='绿地'`、`target_id='G999'` 时被拒绝。
- [ ] `CALL sp_adopt_publicity(5)` 输出的联系方式为 `010****09` 形式。
- [ ] 两个使用相同密码的账号，`password_hash` 不同（盐不同）。
