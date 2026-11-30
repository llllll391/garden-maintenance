# -*- coding: utf-8 -*-
"""持久层实体映射（SQLAlchemy 2.x）

- 映射 12 张核心表，主键策略与 DDL 保持一致：
  * 业务编号类（绿地、工单、作业记录、协议）由业务规则生成，字符串主键；
  * 明细类（物料消耗、履约记录）使用数据库自增或年份流水；
  * 派生列 amount（qty * unit_price）为 MySQL 生成列，映射为 Computed 只读。
- 时间字段统一后缀 _at / _date，枚举字段以字符串 + CHECK 约束落地。
"""
from datetime import datetime
from decimal import Decimal

from sqlalchemy import (
    CHAR, Computed, Date, DateTime, ForeignKey, Integer, Numeric, SmallInteger, String, text,
)
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship


class Base(DeclarativeBase):
    pass


class SysUser(Base):
    __tablename__ = "sys_user"

    user_id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    username: Mapped[str] = mapped_column(String(30), unique=True)
    password_hash: Mapped[str] = mapped_column(CHAR(64))
    salt: Mapped[str] = mapped_column(CHAR(16))
    role_code: Mapped[str] = mapped_column(String(20), ForeignKey("sys_role.role_code"))
    real_name: Mapped[str] = mapped_column(String(20))
    phone: Mapped[str | None] = mapped_column(String(11))
    fail_count: Mapped[int] = mapped_column(default=0)
    is_locked: Mapped[bool] = mapped_column(default=False)
    last_login_at: Mapped[datetime | None] = mapped_column(DateTime)
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=text("CURRENT_TIMESTAMP"))


class MaintainOrg(Base):
    __tablename__ = "maintain_org"

    org_id: Mapped[str] = mapped_column(String(10), primary_key=True)
    org_name: Mapped[str] = mapped_column(String(50), unique=True)
    contact: Mapped[str | None] = mapped_column(String(20))
    phone: Mapped[str | None] = mapped_column(String(11))


class Team(Base):
    __tablename__ = "team"

    team_id: Mapped[str] = mapped_column(String(10), primary_key=True)
    team_name: Mapped[str] = mapped_column(String(30), unique=True)
    leader_name: Mapped[str] = mapped_column(String(20))
    member_count: Mapped[int] = mapped_column(default=1)
    phone: Mapped[str | None] = mapped_column(String(11))
    org_id: Mapped[str] = mapped_column(String(10), ForeignKey("maintain_org.org_id"))


class GreenSpace(Base):
    __tablename__ = "green_space"

    green_id: Mapped[str] = mapped_column(String(12), primary_key=True)
    green_name: Mapped[str] = mapped_column(String(50), unique=True)
    green_type: Mapped[str] = mapped_column(String(10))
    area: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    district: Mapped[str] = mapped_column(String(20))
    maintain_level: Mapped[str] = mapped_column(String(6))
    lng: Mapped[Decimal] = mapped_column(Numeric(9, 6))
    lat: Mapped[Decimal] = mapped_column(Numeric(9, 6))
    built_year: Mapped[int] = mapped_column(SmallInteger)
    org_id: Mapped[str] = mapped_column(String(10), ForeignKey("maintain_org.org_id"))
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=text("CURRENT_TIMESTAMP"))


class MaintainPlan(Base):
    __tablename__ = "maintain_plan"

    plan_id: Mapped[str] = mapped_column(String(16), primary_key=True)
    green_id: Mapped[str] = mapped_column(String(12), ForeignKey("green_space.green_id"))
    maintain_item: Mapped[str] = mapped_column(String(10))
    plan_cycle: Mapped[str] = mapped_column(String(4))
    plan_hours: Mapped[Decimal] = mapped_column(Numeric(5, 1))
    team_id: Mapped[str] = mapped_column(String(10), ForeignKey("team.team_id"))
    is_active: Mapped[bool] = mapped_column(default=True)


class WorkOrder(Base):
    __tablename__ = "work_order"

    order_id: Mapped[str] = mapped_column(String(20), primary_key=True)
    plan_id: Mapped[str | None] = mapped_column(String(16), ForeignKey("maintain_plan.plan_id"))
    green_id: Mapped[str] = mapped_column(String(12), ForeignKey("green_space.green_id"))
    work_type: Mapped[str] = mapped_column(String(10))
    dispatch_at: Mapped[datetime] = mapped_column(DateTime)
    due_at: Mapped[datetime] = mapped_column(DateTime)
    finish_at: Mapped[datetime | None] = mapped_column(DateTime)
    team_id: Mapped[str] = mapped_column(String(10), ForeignKey("team.team_id"))
    order_status: Mapped[str] = mapped_column(String(12), default="已派单")
    acceptor_id: Mapped[int | None] = mapped_column(Integer, ForeignKey("sys_user.user_id"))
    accept_result: Mapped[str | None] = mapped_column(String(16))
    original_order_id: Mapped[str | None] = mapped_column(String(20), ForeignKey("work_order.order_id"))
    rework_seq: Mapped[int] = mapped_column(default=0)

    records: Mapped[list["WorkRecord"]] = relationship(back_populates="order", cascade="all, delete-orphan")


class WorkRecord(Base):
    __tablename__ = "work_record"

    record_id: Mapped[str] = mapped_column(String(20), primary_key=True)
    order_id: Mapped[str] = mapped_column(String(20), ForeignKey("work_order.order_id"))
    worker_name: Mapped[str] = mapped_column(String(20))
    start_at: Mapped[datetime] = mapped_column(DateTime)
    end_at: Mapped[datetime] = mapped_column(DateTime)
    work_hours: Mapped[Decimal] = mapped_column(Numeric(4, 1))
    content: Mapped[str | None] = mapped_column(String(200))
    photo_path: Mapped[str | None] = mapped_column(String(200))
    weather: Mapped[str | None] = mapped_column(String(10))

    order: Mapped[WorkOrder] = relationship(back_populates="records")
    consumes: Mapped[list["MaterialConsume"]] = relationship(back_populates="record", cascade="all, delete-orphan")


class Material(Base):
    __tablename__ = "material"

    material_id: Mapped[str] = mapped_column(String(10), primary_key=True)
    material_name: Mapped[str] = mapped_column(String(40), unique=True)
    category: Mapped[str] = mapped_column(String(10))
    unit: Mapped[str] = mapped_column(String(6))
    unit_price: Mapped[Decimal] = mapped_column(Numeric(8, 2))
    stock_qty: Mapped[Decimal] = mapped_column(Numeric(10, 2), default=Decimal("0"))
    safety_stock: Mapped[Decimal] = mapped_column(Numeric(10, 2), default=Decimal("0"))


class MaterialConsume(Base):
    __tablename__ = "material_consume"

    consume_id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    record_id: Mapped[str] = mapped_column(String(20), ForeignKey("work_record.record_id"))
    material_id: Mapped[str] = mapped_column(String(10), ForeignKey("material.material_id"))
    qty: Mapped[Decimal] = mapped_column(Numeric(8, 2))
    unit: Mapped[str] = mapped_column(String(6))
    unit_price: Mapped[Decimal] = mapped_column(Numeric(8, 2))
    # 生成列：数据库侧计算，ORM 只读
    amount: Mapped[Decimal | None] = mapped_column(Numeric(10, 2), Computed("qty * unit_price", persisted=True))

    record: Mapped[WorkRecord] = relationship(back_populates="consumes")
    material: Mapped[Material] = relationship()


class AdoptApply(Base):
    __tablename__ = "adopt_apply"

    apply_id: Mapped[str] = mapped_column(String(20), primary_key=True)
    applicant_type: Mapped[str] = mapped_column(String(4))
    applicant_name: Mapped[str] = mapped_column(String(50))
    contact: Mapped[str] = mapped_column(String(20))
    target_type: Mapped[str] = mapped_column(String(6))
    target_id: Mapped[str] = mapped_column(String(12))
    adopt_years: Mapped[int] = mapped_column(SmallInteger)
    apply_amount: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    apply_at: Mapped[datetime] = mapped_column(DateTime)
    audit_status: Mapped[str] = mapped_column(String(6), default="待审核")
    auditor_id: Mapped[int | None] = mapped_column(Integer, ForeignKey("sys_user.user_id"))


class AdoptAgreement(Base):
    __tablename__ = "adopt_agreement"

    agreement_id: Mapped[str] = mapped_column(String(20), primary_key=True)
    apply_id: Mapped[str] = mapped_column(String(20), ForeignKey("adopt_apply.apply_id"), unique=True)
    sign_at: Mapped[Date] = mapped_column(Date)
    agreement_amount: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    perform_cycle: Mapped[str] = mapped_column(String(4))
    public_status: Mapped[str] = mapped_column(String(6), default="未公示")


class PerformRecord(Base):
    __tablename__ = "perform_record"

    perform_id: Mapped[str] = mapped_column(String(20), primary_key=True)
    agreement_id: Mapped[str] = mapped_column(String(20), ForeignKey("adopt_agreement.agreement_id"))
    period_no: Mapped[int] = mapped_column(SmallInteger)
    perform_at: Mapped[Date] = mapped_column(Date)
    perform_type: Mapped[str] = mapped_column(String(6))
    content: Mapped[str | None] = mapped_column(String(100))
    confirmer_id: Mapped[int] = mapped_column(Integer, ForeignKey("sys_user.user_id"))