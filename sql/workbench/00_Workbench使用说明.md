# MySQL Workbench 使用说明（三人各自建库）

> 目标：不装命令行、不装 Python，只用 Workbench 把库建起来。
> 前提：本机已装 MySQL Server 8.0.16 及以上（本项目在 8.0.45 上验证），Workbench 8.0。

## 一、先回答最关键的问题

**不能直接拿 `05-SQL脚本/` 里的原版 `03_triggers_proc.sql` 点闪电运行。**
原版是给 mysql 命令行写的，里面有 `DELIMITER $$`，而 Workbench 不认 `DELIMITER`
（它只认分号，自己判断 `BEGIN…END` 到哪里结束），点下去会在 `DELIMITER $$` 这行报语法错误。

其余 5 个脚本（01、02、04、05、06）本来就是纯分号语句，**可以直接点闪电运行**。

**所以请用本文件夹（`Workbench直接运行版/`）里的 6 个脚本，它们是去掉 DELIMITER 的版本。**

## 二、操作步骤（照着做即可）

1. 打开 Workbench，双击自己的连接（Local instance 或学校给的连接），输入密码进入。
2. `File → Open SQL Script…`（快捷键 Ctrl+O），选中 `01_schema.sql`。
3. 在编辑器里按 **Ctrl+Shift+Enter**（或点工具栏第一个黄色闪电），执行整个脚本。
   - 左上角会依次出现执行结果；完成后左侧 `SCHEMAS` 面板右键 → `Refresh All`，能看到 `garden_maintenance` 和 26 张表。
4. 同样的方法依次打开并执行：`02_views.sql` → `03_triggers_proc.sql` → `04_init_data.sql` → `05_business_data.sql`。
5. 想验证执行计划对比，再执行 `06_perf_data.sql`（约 40 秒，会插 5 万工单 + 10 万作业记录）。

执行顺序不能换：02 的视图依赖 01 的表，03 的触发器依赖表，04/05 的数据会触发 03 的校验。

## 三、`03_triggers_proc.sql` 如果仍然报错

Workbench 的语句切分偶尔会把 `CREATE TRIGGER … BEGIN … END` 从中间切断，特征是在
`IF … THEN` 或 `END IF` 附近报 `ERROR 1064`。处理办法（二选一）：

- **逐条执行**：把光标放到某个 `CREATE TRIGGER` 或 `CREATE PROCEDURE` 那一行，
  按 **Ctrl+Enter**（"执行当前语句"），执行完再移到下一个。
- **选中整段执行**：用鼠标选中从 `CREATE TRIGGER` 到 `END;` 的整段，按 Ctrl+Shift+Enter。

执行成功的标志：`SCHEMAS → garden_maintenance → Stored Procedures` 下有 3 个过程，
表的 Triggers 里有 9 个触发器；文件末尾那条 `SELECT` 会打印
`17 视图 / 9 触发器 / 3 过程`。

## 四、其它要注意的地方

| 事项 | 说明 |
| --- | --- |
| 账号权限 | 需要 `CREATE / DROP / CREATE ROUTINE / TRIGGER / REFERENCES / INSERT` 权限；用 root 最省事。学校只给普通账号时，把脚本里的 `garden_maintenance` 全局替换成给你的库名（Ctrl+H）。 |
| `01_schema.sql` 会先删库 | 第一行是 `DROP DATABASE IF EXISTS garden_maintenance;`，重跑会**清空已有数据**，这是刻意的"可重复执行"设计；有数据后别再跑它。 |
| 中文乱码 | 脚本是 UTF-8（无 BOM），Workbench 默认按 UTF-8 打开，不会乱码；若你的 Workbench 改过编码，`Edit → Preferences → General → Encoding` 改回 UTF-8。 |
| 时间/时区 | 脚本里的时间都是 `DATETIME`，不做时区转换；同学机器时区不同不影响建库。 |
| 执行计划截图 | 想自己看效果，执行 `queries/q_explain_noindex.sql` 之类脚本，前面的 `EXPLAIN ANALYZE` 会输出表格。 |
| 报 `ERROR 1273 Unknown collation` | MySQL 版本低于 8.0，`utf8mb4_0900_ai_ci` 不存在；把脚本里的该排序规则替换为 `utf8mb4_general_ci`。 |
| 报 `ERROR 3823` | 说明 03 脚本被旧版本覆盖了（旧版把药剂列写进了 CHECK）；用本文件夹的 03。 |

## 五、验证建库成功（可选）

依次执行下面 3 条，结果应为 `26 / 17 / 9 / 3`：

```sql
SELECT COUNT(*) FROM information_schema.tables
 WHERE table_schema='garden_maintenance' AND table_type='BASE TABLE';
SELECT COUNT(*) FROM information_schema.views WHERE table_schema='garden_maintenance';
SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='garden_maintenance';
SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='garden_maintenance';
```
