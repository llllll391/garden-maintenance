# 城市园林绿化智慧养护系统（数据库原理及应用课程设计）

北京林业大学　2026—2027 学年第 1 学期　数据库原理及应用　大课设
案例：**城市园林绿化智慧养护系统**（2026 年 AI 融合版任务书）

## 一、项目简介

面向城市园林绿化日常养护的数据库设计与实现，覆盖 5 条业务线：

| 业务线 | 主责人 | 核心内容 |
| --- | --- | --- |
| L1 绿地资源与古树名木管理 | 成员 A（组长） | 绿地普查建档、古树登记、植物配置、年度台账 |
| L2 养护工单与作业管理 | 成员 A（组长） | 计划—工单—作业—验收—返工全流程、物料领用 |
| L3 病虫害监测与防治 | 成员 B | 监测上报、危害预警、防治登记、效果复核 |
| L4 灌溉与设施运行管理 | 成员 B | 灌溉用水、设施巡检、故障转维修、用水考核 |
| L5 公众服务与认建认养 | 成员 C | 认养申请—审核—签约—公示—履约、公众反馈 |
| 账号与权限 | 成员 C | RBAC、密码加盐、登录锁定 |

## 二、技术栈

- DBMS：MySQL 8.0.45（InnoDB，utf8mb4／utf8mb4_0900_ai_ci，REPEATABLE READ）
- 持久层：Python 3.12 + SQLAlchemy 2.1 + PyMySQL 2.2
- 测试：pytest 9
- 规模：26 张表、17 个视图、9 个触发器、3 个存储过程、33 个外键

## 三、快速开始

```bash
# 1. 建库与建表（按编号顺序执行，脚本可重复执行）
mysql -uroot -p < sql/01_schema.sql
mysql -uroot -p < sql/02_views.sql
mysql -uroot -p < sql/03_triggers_proc.sql

# 2. 初始化数据
mysql -uroot -p < sql/04_init_data.sql
mysql -uroot -p < sql/05_business_data.sql

# 3. 压测数据（可选，约 40 秒，用于验证执行计划）
mysql -uroot -p < sql/06_perf_data.sql

# 4. 持久层测试
cd persist
pip install -r requirements.txt
python -m pytest -v test_persist.py
```

默认连接串：`mysql+pymysql://root:<密码>@127.0.0.1:3306/garden_maintenance?charset=utf8mb4`，
可通过环境变量 `GARDEN_DB_URL` 覆盖。

## 四、目录结构

| 目录 | 内容 |
| --- | --- |
| `sql/` | 建库、建表、视图、触发器与过程、初始化数据、压测数据、查询脚本 |
| `persist/` | SQLAlchemy 实体映射、DAO 与跨表业务方法、pytest 用例 |
| `figures/` | 用例图、鲁棒图、局部／全局 E-R 图（PNG + PlantUML／Mermaid 源） |
| `screenshots/` | 执行结果与验证截图（对应报告图号） |
| `docs/` | 小组报告、个人报告、会议纪要、AI 日志 |

## 五、约定

- 表名小写下划线；外键 `表名_id`；布尔 `is_` 前缀；时间 `_at`（时刻）／`_date`（日期）。
- 枚举用 CHECK 约束，取值超过 10 项才拆字典表。
- 提交信息格式：`[业务线][类型] 说明 [AI-编号]`，例：`[L2][DDL] 新增工单表与返工唯一约束 [AI-9]`。
- 详细规范见 `分支与提交规范.md`。

## 六、许可与声明

课程设计用途。报告中所有测试数据为构造数据，不含真实个人信息；AI 使用情况见 `docs/ai-log.md`。
