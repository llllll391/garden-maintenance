# -*- coding: utf-8 -*-
"""DAO 与跨表业务方法

事务边界约定：
- 每个业务方法是一个工作单元（Unit of Work），由调用方传入 Session，
  方法内部 commit；任一步失败则 rollback，保证“工单 + 作业记录 + 物料消耗”原子性。
- 数据库触发器兜底（库存不足、状态回退、协议金额超限），
  应用层捕获 DBAPIError 后统一转换为 BusinessError，便于上层返回友好提示。
"""
from datetime import datetime, date
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.exc import DBAPIError, IntegrityError
from sqlalchemy.orm import Session

from models import (
    AdoptAgreement, AdoptApply, GreenSpace, Material, MaterialConsume,
    PerformRecord, WorkOrder, WorkRecord,
)


class BusinessError(Exception):
    """业务规则校验失败（含数据库触发器抛出的 45000 错误）"""


def _wrap_db_error(exc: Exception) -> BusinessError:
    msg = str(getattr(exc, "orig", exc))
    for token in ("物料库存不足", "工单状态只能单向流转", "协议金额不得超过申请金额",
                  "化学防治必须指定药剂", "认养对象不存在"):
        if token in msg:
            return BusinessError(token)
    if "Duplicate entry" in msg:
        return BusinessError("唯一约束冲突：" + msg.split("for key")[0].strip())
    return BusinessError(msg)


class WorkOrderService:
    """L2 养护工单与作业管理：建单、登记作业与物料、验收与返工"""

    def __init__(self, session: Session):
        self.s = session

    # ---------- 正常流程：建单 + 作业记录 + 物料消耗 ----------
    def create_order(self, order_id: str, green_id: str, team_id: str, work_type: str,
                     dispatch_at: datetime, due_at: datetime,
                     record_id: str, worker: str, start_at: datetime, end_at: datetime,
                     hours: Decimal, materials: list[tuple[str, Decimal]]) -> WorkOrder:
        try:
            order = WorkOrder(order_id=order_id, green_id=green_id, team_id=team_id,
                              work_type=work_type, dispatch_at=dispatch_at, due_at=due_at,
                              order_status="已派单")
            self.s.add(order)
            self.s.flush()

            record = WorkRecord(record_id=record_id, order_id=order_id, worker_name=worker,
                                start_at=start_at, end_at=end_at, work_hours=hours,
                                content="自动化测试登记", weather="晴")
            self.s.add(record)
            self.s.flush()

            for material_id, qty in materials:
                m = self.s.get(Material, material_id)
                if m is None:
                    raise BusinessError(f"物料不存在：{material_id}")
                self.s.add(MaterialConsume(record_id=record_id, material_id=material_id,
                                           qty=qty, unit=m.unit, unit_price=m.unit_price))
                self.s.flush()          # 触发器在此校验库存并扣减
            self.s.commit()
            return order
        except (DBAPIError, IntegrityError) as exc:
            self.s.rollback()
            raise _wrap_db_error(exc) from exc
        except BusinessError:
            self.s.rollback()
            raise

    # ---------- 验收：通过则置“已验收”，不通过则生成返工单 ----------
    def accept(self, order_id: str, acceptor_id: int, result: str,
               rework_order_id: str | None = None, rework_due: datetime | None = None) -> str:
        try:
            order = self.s.get(WorkOrder, order_id, with_for_update=True)
            if order is None:
                raise BusinessError(f"工单不存在：{order_id}")
            if order.order_status != "已完工":
                raise BusinessError("只有已完工工单可以验收")

            if result == "通过":
                order.order_status = "已验收"
                order.accept_result = "通过"
                order.acceptor_id = acceptor_id
                self.s.commit()
                return "已验收"

            # 不通过：原单记录结论，另建返工单并关联原单
            order.accept_result = "不通过"
            order.acceptor_id = acceptor_id
            order.order_status = "已验收"
            if not rework_order_id:
                raise BusinessError("验收不通过必须提供返工单号")
            self.s.add(WorkOrder(order_id=rework_order_id, plan_id=order.plan_id,
                                 green_id=order.green_id, work_type=order.work_type,
                                 dispatch_at=datetime.now(), due_at=rework_due or order.due_at,
                                 team_id=order.team_id, order_status="已派单",
                                 original_order_id=order_id,
                                 rework_seq=(order.rework_seq or 0) + 1))
            self.s.commit()
            return "返工"
        except (DBAPIError, IntegrityError) as exc:
            self.s.rollback()
            raise _wrap_db_error(exc) from exc
        except BusinessError:
            self.s.rollback()
            raise

    # ---------- 库存查询（幂等只读方法） ----------
    def stock_of(self, material_id: str) -> Decimal:
        return self.s.get(Material, material_id).stock_qty


class AdoptService:
    """L5 公众服务：认养申请审核、协议签订、履约登记"""

    def __init__(self, session: Session):
        self.s = session

    def apply(self, apply_id: str, applicant_type: str, name: str, contact: str,
              target_type: str, target_id: str, years: int, amount: Decimal) -> AdoptApply:
        try:
            a = AdoptApply(apply_id=apply_id, applicant_type=applicant_type,
                           applicant_name=name, contact=contact, target_type=target_type,
                           target_id=target_id, adopt_years=years, apply_amount=amount,
                           apply_at=datetime.now(), audit_status="待审核")
            self.s.add(a)
            self.s.commit()
            return a
        except (DBAPIError, IntegrityError) as exc:
            self.s.rollback()
            raise _wrap_db_error(exc) from exc

    def audit(self, apply_id: str, auditor_id: int, passed: bool) -> None:
        a = self.s.get(AdoptApply, apply_id)
        if a is None:
            raise BusinessError("申请不存在")
        a.audit_status = "通过" if passed else "驳回"
        a.auditor_id = auditor_id
        self.s.commit()

    def sign(self, agreement_id: str, apply_id: str, amount: Decimal,
             cycle: str, sign_at: date | None = None) -> AdoptAgreement:
        try:
            a = AdoptAgreement(agreement_id=agreement_id, apply_id=apply_id,
                               sign_at=sign_at or date.today(), agreement_amount=amount,
                               perform_cycle=cycle, public_status="未公示")
            self.s.add(a)
            self.s.commit()          # 触发器校验：申请已通过且金额不超上限
            return a
        except (DBAPIError, IntegrityError) as exc:
            self.s.rollback()
            raise _wrap_db_error(exc) from exc

    def perform(self, perform_id: str, agreement_id: str, period_no: int,
                content: str, confirmer_id: int) -> PerformRecord:
        try:
            p = PerformRecord(perform_id=perform_id, agreement_id=agreement_id,
                              period_no=period_no, perform_at=date.today(),
                              perform_type="资金", content=content, confirmer_id=confirmer_id)
            self.s.add(p)
            self.s.commit()          # 唯一约束 (agreement_id, period_no)
            return p
        except (DBAPIError, IntegrityError) as exc:
            self.s.rollback()
            raise _wrap_db_error(exc) from exc


class ReportService:
    """只读统计：给个人报告提供可复现的查询封装"""

    def __init__(self, session: Session):
        self.s = session

    def accept_rate_by_district(self) -> list[tuple]:
        stmt = (
            select(GreenSpace.district,
                   func.count(WorkOrder.order_id).label("orders"),
                   func.sum(func.if_(WorkOrder.order_status == "已验收", 1, 0)).label("accepted"))
            .join(WorkOrder, WorkOrder.green_id == GreenSpace.green_id)
            .group_by(GreenSpace.district)
        )
        return self.s.execute(stmt).all()