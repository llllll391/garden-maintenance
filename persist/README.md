# 持久层代码（Python 3.12 + SQLAlchemy 2.x）

| 文件 | 说明 |
| --- | --- |
| `models.py` | 12 张核心表的声明式映射（业务编号主键、生成列 amount 只读、枚举以 CHECK 落地） |
| `dao.py` | `WorkOrderService`（建单/验收/返工）、`AdoptService`（申请/审核/签约/履约）、`ReportService` |
| `test_persist.py` | 7 个 pytest 用例：正常 2 个、边界 1 个、异常 4 个 |

## 运行

```bash
pip install -r requirements.txt
set GARDEN_DB_URL=mysql+pymysql://root:你的密码@127.0.0.1:3306/garden_maintenance?charset=utf8mb4
python -m pytest -v test_persist.py
```

预期结果：`7 passed`。

## 事务边界

- `create_order`：工单 → 作业记录 → 物料明细，逐条 `flush()`；触发器校验库存，任一步失败整体 `rollback`。
- `accept`：`SELECT … FOR UPDATE` 锁工单行，状态非法或重复验收抛 `BusinessError` 并回滚。
- `AdoptService.sign`：协议金额上限由 `trg_agreement_amount` 在数据库侧兜底，应用层只做异常翻译。
