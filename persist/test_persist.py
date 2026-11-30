# -*- coding: utf-8 -*-
"""持久层测试：单元测试（正常/边界/异常）+ 集成测试（真实 MySQL）

运行：python -m pytest -v test_persist.py
"""
import os
from datetime import datetime, timedelta
from decimal import Decimal

import pytest
from sqlalchemy import create_engine, func, select
from sqlalchemy.orm import Session

from dao import AdoptService, BusinessError, WorkOrderService
from models import AdoptAgreement, AdoptApply, Base, Material, MaterialConsume, PerformRecord, WorkOrder, WorkRecord

DB_URL = os.environ.get(
    "GARDEN_DB_URL",
    "mysql+pymysql://root:cjy10086@127.0.0.1:3306/garden_maintenance?charset=utf8mb4",
)


@pytest.fixture(scope="session")
def engine():
    eng = create_engine(DB_URL, future=True, pool_pre_ping=True)
    yield eng
    eng.dispose()


@pytest.fixture()
def session(engine):
    s = Session(engine, future=True)
    yield s
    s.close()


def _cleanup(s: Session, order_ids, apply_ids):
    s.rollback()
    s.execute(MaterialConsume.__table__.delete().where(
        MaterialConsume.record_id.in_(select(WorkRecord.record_id).where(WorkRecord.order_id.in_(order_ids)))))
    s.execute(WorkRecord.__table__.delete().where(WorkRecord.order_id.in_(order_ids)))
    s.execute(WorkOrder.__table__.delete().where(WorkOrder.order_id.in_(order_ids)))
    s.execute(PerformRecord.__table__.delete().where(
        PerformRecord.agreement_id.in_(select(AdoptAgreement.agreement_id).where(
            AdoptAgreement.apply_id.in_(apply_ids)))))
    s.execute(AdoptAgreement.__table__.delete().where(AdoptAgreement.apply_id.in_(apply_ids)))
    s.execute(AdoptApply.__table__.delete().where(AdoptApply.apply_id.in_(apply_ids)))
    s.commit()


# ------------------------------------------------------------------ 正常流程
def test_create_order_with_material_deducts_stock(session):
    """集成测试：建单 + 作业记录 + 物料消耗，库存应精确扣减"""
    svc = WorkOrderService(session)
    before = svc.stock_of("MT01")
    oid, rid = "T_ORDER_001", "T_REC_001"
    try:
        svc.create_order(oid, "G001", "TM01", "施肥",
                         datetime(2026, 11, 20, 8, 0), datetime(2026, 11, 21, 18, 0),
                         rid, "测试员", datetime(2026, 11, 20, 9, 0),
                         datetime(2026, 11, 20, 17, 0), Decimal("8.0"),
                         [("MT01", Decimal("10.00"))])
        after = svc.stock_of("MT01")
        assert before - after == Decimal("10.00"), "库存扣减应等于领用数量"
        rec = session.get(WorkRecord, rid)
        assert rec is not None and rec.work_hours == Decimal("8.0")
        consume = session.execute(
            select(MaterialConsume).where(MaterialConsume.record_id == rid)).scalar_one()
        assert consume.amount == Decimal("38.00"), "生成列 amount = qty * unit_price"
    finally:
        _cleanup(session, [oid], [])


# ------------------------------------------------------------------ 边界
def test_create_order_exact_stock(session):
    """边界测试：领用数量正好等于库存，应成功且库存归零"""
    svc = WorkOrderService(session)
    m = Material(material_id="MT_T1", material_name="边界测试物料", category="耗材",
                 unit="个", unit_price=Decimal("1.00"),
                 stock_qty=Decimal("5.00"), safety_stock=Decimal("0.00"))
    session.add(m)
    session.commit()
    oid, rid = "T_ORDER_002", "T_REC_002"
    try:
        svc.create_order(oid, "G001", "TM01", "补植",
                         datetime(2026, 11, 20, 8, 0), datetime(2026, 11, 21, 18, 0),
                         rid, "测试员", datetime(2026, 11, 20, 9, 0),
                         datetime(2026, 11, 20, 12, 0), Decimal("3.0"),
                         [("MT_T1", Decimal("5.00"))])
        assert svc.stock_of("MT_T1") == Decimal("0.00")
    finally:
        _cleanup(session, [oid], [])
        session.execute(Material.__table__.delete().where(Material.material_id == "MT_T1"))
        session.commit()


# ------------------------------------------------------------------ 异常
def test_create_order_insufficient_stock_rolls_back(session):
    """异常测试：库存不足时触发器拦截，工单与作业记录必须整体回滚"""
    svc = WorkOrderService(session)
    oid, rid = "T_ORDER_003", "T_REC_003"
    with pytest.raises(BusinessError) as ei:
        svc.create_order(oid, "G001", "TM01", "施肥",
                         datetime(2026, 11, 20, 8, 0), datetime(2026, 11, 21, 18, 0),
                         rid, "测试员", datetime(2026, 11, 20, 9, 0),
                         datetime(2026, 11, 20, 17, 0), Decimal("8.0"),
                         [("MT03", Decimal("999999.00"))])
    assert "库存不足" in str(ei.value)
    assert session.get(WorkOrder, oid) is None, "失败事务不得残留工单"
    assert session.get(WorkRecord, rid) is None, "失败事务不得残留作业记录"


def test_accept_requires_finished_status(session):
    """异常测试：未完工工单不能验收"""
    svc = WorkOrderService(session)
    session.add(WorkOrder(order_id="T_ORDER_004", green_id="G001", team_id="TM01",
                          work_type="修剪", dispatch_at=datetime(2026, 11, 20, 8, 0),
                          due_at=datetime(2026, 11, 21, 18, 0), order_status="作业中"))
    session.commit()
    try:
        with pytest.raises(BusinessError) as ei:
            svc.accept("T_ORDER_004", 7, "通过")
        assert "已完工" in str(ei.value)
        assert session.get(WorkOrder, "T_ORDER_004").order_status == "作业中"
    finally:
        _cleanup(session, ["T_ORDER_004"], [])


def test_accept_twice_blocked_by_state_machine(session):
    """异常测试：已验收工单再次验收，状态机触发器应拦截（数据库兜底）"""
    svc = WorkOrderService(session)
    session.add(WorkOrder(order_id="T_ORDER_005", green_id="G001", team_id="TM01",
                          work_type="修剪", dispatch_at=datetime(2026, 11, 20, 8, 0),
                          due_at=datetime(2026, 11, 21, 18, 0),
                          finish_at=datetime(2026, 11, 21, 10, 0), order_status="已完工"))
    session.commit()
    try:
        assert svc.accept("T_ORDER_005", 7, "通过") == "已验收"
        with pytest.raises(BusinessError):
            svc.accept("T_ORDER_005", 7, "通过")
        assert session.get(WorkOrder, "T_ORDER_005").order_status == "已验收"
    finally:
        _cleanup(session, ["T_ORDER_005"], [])


def test_agreement_amount_cannot_exceed_apply(session):
    """异常测试：协议金额超过申请金额，触发器拒绝且不落库"""
    svc = AdoptService(session)
    aid = "T_APPLY_001"
    try:
        svc.apply(aid, "个人", "测试认养人", "13900000000", "绿地", "G001", 2, Decimal("5000.00"))
        svc.audit(aid, 7, True)
        with pytest.raises(BusinessError) as ei:
            svc.sign("T_AGR_001", aid, Decimal("9000.00"), "年")
        assert "不得超过" in str(ei.value)
        assert session.get(AdoptAgreement, "T_AGR_001") is None
    finally:
        _cleanup(session, [], [aid])


def test_perform_period_unique(session):
    """异常测试：同一协议同一期次重复登记，唯一约束拒绝"""
    svc = AdoptService(session)
    aid = "T_APPLY_002"
    try:
        svc.apply(aid, "单位", "测试单位", "010-88880000", "绿地", "G002", 1, Decimal("3000.00"))
        svc.audit(aid, 7, True)
        svc.sign("T_AGR_002", aid, Decimal("3000.00"), "季")
        svc.perform("T_PERF_001", "T_AGR_002", 1, "首期资金", 7)
        with pytest.raises(BusinessError) as ei:
            svc.perform("T_PERF_002", "T_AGR_002", 1, "重复登记", 7)
        assert "唯一约束" in str(ei.value)
    finally:
        _cleanup(session, [], [aid])