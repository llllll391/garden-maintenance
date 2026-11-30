-- 说明：本文件为 MySQL Workbench 版本，已去掉 DELIMITER，语句以分号结尾。
-- =====================================================================
-- 03_triggers_proc.sql  触发器 9 个 + 存储过程 3 个
-- 每条业务线至少 1 个；均说明触发时机、幂等性、异常处理与回滚策略
-- =====================================================================
USE garden_maintenance;
SET NAMES utf8mb4;

DROP TRIGGER IF EXISTS trg_ancient_tree_rejuv;
DROP TRIGGER IF EXISTS trg_order_status_flow;
DROP TRIGGER IF EXISTS trg_consume_stock_check;
DROP TRIGGER IF EXISTS trg_consume_stock_deduct;
DROP TRIGGER IF EXISTS trg_pest_control_chem;
DROP TRIGGER IF EXISTS trg_facility_fault_sync;
DROP TRIGGER IF EXISTS trg_adopt_apply_target;
DROP TRIGGER IF EXISTS trg_agreement_amount;
DROP TRIGGER IF EXISTS trg_feedback_reply;

-- ---------------------------------------------------------------------
-- L1：古树复壮次数只能增加，不能回退（审计要求）
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_ancient_tree_rejuv
BEFORE UPDATE ON ancient_tree
FOR EACH ROW
BEGIN
    IF NEW.rejuvenate_count < OLD.rejuvenate_count THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '古树复壮次数只能增加，不允许回退';
    END IF;
    IF NEW.tree_age < OLD.tree_age THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '古树树龄不允许调小';
    END IF;
END;

-- ---------------------------------------------------------------------
-- L2-1：工单状态单向流转（已验收不可回退；验收须先完工）
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_order_status_flow
BEFORE UPDATE ON work_order
FOR EACH ROW
BEGIN
    IF NEW.order_status <> OLD.order_status THEN
        IF NOT (
               (OLD.order_status = '待派单' AND NEW.order_status IN ('已派单','已作废'))
            OR (OLD.order_status = '已派单' AND NEW.order_status IN ('作业中','已作废'))
            OR (OLD.order_status = '作业中' AND NEW.order_status IN ('已完工','已作废'))
            OR (OLD.order_status = '已完工' AND NEW.order_status IN ('已验收'))
        ) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '工单状态只能单向流转，已验收/已作废的工单不可回退';
        END IF;
    END IF;
    IF NEW.order_status = '已验收' AND NEW.finish_at IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '未完工的工单不能验收';
    END IF;
END;

-- ---------------------------------------------------------------------
-- L2-2：物料领用前校验库存（BEFORE）+ 扣减库存（AFTER）
--      异常时 SIGNAL 使整个语句回滚，库存不会被扣减
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_consume_stock_check
BEFORE INSERT ON material_consume
FOR EACH ROW
BEGIN
    DECLARE v_stock DECIMAL(10,2);
    SELECT stock_qty INTO v_stock FROM material WHERE material_id = NEW.material_id FOR UPDATE;
    IF v_stock IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '物料不存在';
    END IF;
    IF v_stock < NEW.qty THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '物料库存不足，领用失败';
    END IF;
END;

CREATE TRIGGER trg_consume_stock_deduct
AFTER INSERT ON material_consume
FOR EACH ROW
BEGIN
    UPDATE material
       SET stock_qty = stock_qty - NEW.qty
     WHERE material_id = NEW.material_id;
END;

-- ---------------------------------------------------------------------
-- L3：化学防治必须填药剂，安全间隔期自动取药剂字典值
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_pest_control_chem
BEFORE INSERT ON pest_control
FOR EACH ROW
BEGIN
    DECLARE v_interval SMALLINT;
    IF NEW.method = '化学' AND NEW.pesticide_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '化学防治必须指定药剂';
    END IF;
    IF NEW.pesticide_id IS NOT NULL THEN
        SELECT safety_interval INTO v_interval FROM pesticide WHERE pesticide_id = NEW.pesticide_id;
        IF NEW.safety_interval IS NULL THEN
            SET NEW.safety_interval = v_interval;
        END IF;
    END IF;
END;

-- ---------------------------------------------------------------------
-- L4：巡检“转维修”且未闭环时，设施状态自动置“故障”；闭环后恢复“正常”
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_facility_fault_sync
AFTER INSERT ON facility_inspect
FOR EACH ROW
BEGIN
    IF NEW.handle_type = '转维修' AND NEW.finish_at IS NULL THEN
        UPDATE irrigation_facility SET status = '故障' WHERE facility_id = NEW.facility_id;
    END IF;
END;

-- ---------------------------------------------------------------------
-- L5-1：认养对象多态校验（类型与编号必须对应真实对象）
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_adopt_apply_target
BEFORE INSERT ON adopt_apply
FOR EACH ROW
BEGIN
    IF NEW.target_type = '绿地' THEN
        IF NOT EXISTS (SELECT 1 FROM green_space WHERE green_id = NEW.target_id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '认养对象不存在：绿地编号无效';
        END IF;
    ELSEIF NEW.target_type = '古树' THEN
        IF NOT EXISTS (SELECT 1 FROM ancient_tree WHERE tree_id = NEW.target_id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '认养对象不存在：古树编号无效';
        END IF;
    ELSEIF NEW.target_type = '设施' THEN
        IF NOT EXISTS (SELECT 1 FROM irrigation_facility WHERE facility_id = NEW.target_id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '认养对象不存在：设施编号无效';
        END IF;
    END IF;
END;

-- ---------------------------------------------------------------------
-- L5-2：协议金额不得超过申请金额，且申请须已审核通过
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_agreement_amount
BEFORE INSERT ON adopt_agreement
FOR EACH ROW
BEGIN
    DECLARE v_amount DECIMAL(10,2);
    DECLARE v_status VARCHAR(6);
    SELECT apply_amount, audit_status INTO v_amount, v_status
      FROM adopt_apply WHERE apply_id = NEW.apply_id;
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '申请不存在';
    END IF;
    IF v_status <> '通过' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '申请未审核通过，不能签订协议';
    END IF;
    IF NEW.agreement_amount > v_amount THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '协议金额不得超过申请金额';
    END IF;
END;

-- ---------------------------------------------------------------------
-- L5-3：反馈办结时自动补回复时间（幂等：已有时间不覆盖）
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_feedback_reply
BEFORE UPDATE ON public_feedback
FOR EACH ROW
BEGIN
    IF NEW.handle_status = '已办结' AND NEW.reply_at IS NULL THEN
        SET NEW.reply_at = NOW();
    END IF;
END;

-- ---------------------------------------------------------------------
-- 存储过程 1：年度绿地资源台账（L1）
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_green_ledger;
CREATE PROCEDURE sp_green_ledger(
    IN  p_year   SMALLINT,
    OUT p_green_cnt INT,
    OUT p_total_area DECIMAL(12,2),
    OUT p_tree_cnt INT
)
BEGIN
    SELECT COUNT(*) INTO p_green_cnt FROM green_space WHERE built_year <= p_year;
    SELECT COALESCE(SUM(area), 0) INTO p_total_area FROM green_space WHERE built_year <= p_year;
    SELECT COUNT(*) INTO p_tree_cnt
      FROM ancient_tree t
      JOIN green_space g ON t.green_id = g.green_id
     WHERE g.built_year <= p_year;

    SELECT g.maintain_level,
           COUNT(*) AS green_cnt,
           ROUND(SUM(g.area), 2) AS total_area
      FROM green_space g
     WHERE g.built_year <= p_year
     GROUP BY g.maintain_level
     ORDER BY g.maintain_level;
END;

-- ---------------------------------------------------------------------
-- 存储过程 2：超期工单清单（L2）
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_order_overdue;
CREATE PROCEDURE sp_order_overdue(IN p_hours INT, IN p_limit INT, OUT p_overdue_cnt INT)
BEGIN
    -- 参数：p_hours 超期小时阈值，p_limit 返回条数上限，p_overdue_cnt 输出超期总数
    SELECT COUNT(*) INTO p_overdue_cnt
      FROM work_order
     WHERE order_status NOT IN ('已验收','已作废')
       AND due_at < DATE_SUB(NOW(), INTERVAL p_hours HOUR);

    SELECT o.order_id AS 工单号, g.green_name AS 绿地, t.team_name AS 班组,
           o.order_status AS 状态, TIMESTAMPDIFF(HOUR, o.due_at, NOW()) AS 超期小时
      FROM work_order o
      JOIN green_space g ON o.green_id = g.green_id
      JOIN team t        ON o.team_id = t.team_id
     WHERE o.order_status NOT IN ('已验收','已作废')
       AND o.due_at < DATE_SUB(NOW(), INTERVAL p_hours HOUR)
     ORDER BY 超期小时 DESC
     LIMIT p_limit;
END;
-- ---------------------------------------------------------------------
-- 存储过程 3：认养公示清单（L5，联系方式脱敏）
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_adopt_publicity;
CREATE PROCEDURE sp_adopt_publicity(IN p_limit INT)
BEGIN
    SELECT agreement_id    AS 协议编号,
           applicant_name  AS 认养人,
           contact_masked  AS 联系方式,
           target_type     AS 对象类型,
           target_id       AS 对象编号,
           adopt_years     AS 认养年限,
           agreement_amount AS 协议金额,
           public_status   AS 公示状态
      FROM v_adopt_publicity
     WHERE public_status = '已公示'
     ORDER BY agreement_amount DESC
     LIMIT p_limit;
END;

SELECT '视图/触发器/存储过程创建完成' AS msg,
       (SELECT COUNT(*) FROM information_schema.views
         WHERE table_schema = 'garden_maintenance') AS view_cnt,
       (SELECT COUNT(*) FROM information_schema.triggers
         WHERE trigger_schema = 'garden_maintenance') AS trigger_cnt,
       (SELECT COUNT(*) FROM information_schema.routines
         WHERE routine_schema = 'garden_maintenance') AS routine_cnt;