# SQL 脚本说明

## 零、用 MySQL Workbench 的同学看这里

本目录是 **mysql 命令行版**，其中 `03_triggers_proc.sql` 用了 `DELIMITER $$`——Workbench 不支持这个命令，直接点闪电会在那一行报语法错。

用 Workbench 请打开 **`Workbench直接运行版/`** 子目录（6 个脚本已去掉 DELIMITER，语句全部分号结尾），步骤见其中的 `00_Workbench使用说明.md`：

1. Workbench 里 `File → Open SQL Script` 打开 `01_schema.sql`；
2. 按 **Ctrl+Shift+Enter**（工具栏第一个黄色闪电）整份执行；
3. 依次执行 `02 → 03 → 04 → 05`（顺序不能换），需要压测数据再执行 `06`；
4. `03` 若在某个 `CREATE TRIGGER` 处报 `ERROR 1064`，把光标放到该 `CREATE` 行按 **Ctrl+Enter** 逐条执行即可。

该版本已实测：6 个脚本一次跑完，得到 26 表 / 17 视图 / 9 触发器 / 3 过程 / 5 万工单。

## 一、执行顺序（命令行，务必按编号）

| 脚本 | 内容 | 规模 | 备注 |
| --- | --- | --- | --- |
| `01_schema.sql` | 建库 + 26 张表 + 生成列 + 33 个外键 | 26 表 | 含 `DROP TABLE IF EXISTS`，可重复执行 |
| `02_views.sql` | 17 个视图（含脱敏视图 `v_adopt_publicity`、`v_user_login`） | 17 视图 | 依赖 01 |
| `03_triggers_proc.sql` | 9 个触发器 + 3 个存储过程 | 9 + 3 | 结束会打印核验行：17 视图 / 9 触发器 / 3 过程 |
| `04_init_data.sql` | 角色、权限、用户、养护单位、班组、植物、物料、病虫害、药剂 | 字典 + 基础数据 | 默认密码 `Garden@2026`（已加盐哈希） |
| `05_business_data.sql` | 12 绿地、12 古树、13 工单（含返工链）、12 作业记录等 | 各表 10—16 行 | 触发器会同步扣减库存、累加复壮次数 |
| `06_perf_data.sql` | 压测数据 | work_order 50000、work_record 100012 | 约 40 秒，仅用于执行计划对比 |

命令行示例（Windows）：

```powershell
$env:MYSQL_PWD='你的密码'
$mysql = 'D:\MySQL\MySQL Server 8.0\bin\mysql.exe'   # 换成你的安装路径
& $mysql -uroot --default-character-set=utf8mb4 -t < 01_schema.sql
```

> 注意：含触发器的脚本用 `<` 重定向而不是 `-e "source ..."`，否则遇到 `DELIMITER` 会报错。

## 二、`queries/` 目录

| 文件 | 用途 | 对应报告 |
| --- | --- | --- |
| `q1_green_perf.sql` | 各行政区养护工单完成率（3 表连接 + 聚合 + CASE） | 图 6-1（团队 SQL-1） |
| `q2_team_hours.sql` | 班组月度工时排名与环比（RANK + LAG 窗口函数） | 图 6-2（SQL-2） |
| `q3_pest_cover.sql` | 监测绿地防治覆盖率与重度未防治清单（LEFT JOIN + NOT EXISTS） | 图 6-3（SQL-3） |
| `q4_overdue_null.sql` | null 安全外连接：无作业记录的工单、无验收人的工单 | 图 6-4（SQL-4） |
| `q5_adopt_page.sql` | 认养金额分页与排名（ROW_NUMBER + EXISTS） | 图 6-5（SQL-5） |
| `qa_person.sql` / `qa_alt.sql` | 成员 A 三条查询的写法 A 与写法 B | 表 3-3、图 3-1／3-2（个人报告 A） |
| `qb_person.sql` / `qb_alt.sql` | 成员 B 同上 | 个人报告 B |
| `qc_person.sql` / `qc_alt.sql` | 成员 C 同上 | 个人报告 C |
| `q_constraint_1—4.sql` | 8 个约束有效性验证场景（故意插脏数据） | 表 7-3、图 7-3—7-6 |
| `q_proc_1—3.sql` | 3 个存储过程的调用 | 图 8-1—8-3 |
| `q_explain_before/noindex/reindex.sql` | 索引优化前后的执行计划对比 | 表 6-6、图 6-6—6-8 |
| `q_overview_1/2.sql` | 对象数量与表行数核验 | 图 7-1／7-2 |

约束验证脚本请用 `--force` 执行，让每条错误都被记录后再继续：

```powershell
mysql.exe -uroot --default-character-set=utf8mb4 --force < queries\q_constraint_1.sql
```