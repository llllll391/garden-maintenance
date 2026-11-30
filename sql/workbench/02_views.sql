-- =====================================================================
-- 02_views_triggers.sql  索引补充 + 视图（16）+ 触发器（9）+ 存储过程（3）
-- 每条业务线：≥3 视图、≥1 存储过程或触发器
-- =====================================================================
USE garden_maintenance;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 一、补充索引（针对典型查询：时间范围、状态+时间、多表连接）
-- ---------------------------------------------------------------------
CREATE INDEX idx_record_order_start   ON work_record (order_id, start_at);
CREATE INDEX idx_order_status_due     ON work_order (order_status, due_at);
CREATE INDEX idx_monitor_pest_time    ON pest_monitor (pest_id, monitor_at);
CREATE INDEX idx_irr_start            ON irrigation_record (start_at);
CREATE INDEX idx_apply_audit_time     ON adopt_apply (audit_status, apply_at);

-- ---------------------------------------------------------------------
-- 二、视图
-- ---------------------------------------------------------------------
-- ============ L1 绿地资源与古树名木 ============
CREATE OR REPLACE VIEW v_green_resource_summary AS
SELECT g.green_id,
       g.green_name,
       g.green_type,
       g.district,
       g.maintain_level,
       g.area,
       (SELECT COUNT(*) FROM ancient_tree t WHERE t.green_id = g.green_id) AS tree_cnt,
       (SELECT COUNT(*) FROM plant_config c WHERE c.green_id = g.green_id) AS plant_kind_cnt,
       (SELECT COALESCE(SUM(c.plant_num), 0) FROM plant_config c WHERE c.green_id = g.green_id) AS plant_total_num
FROM green_space g;

CREATE OR REPLACE VIEW v_ancient_tree_health AS
SELECT t.tree_id,
       t.species_name,
       t.tree_age,
       t.protect_level,
       t.health_status,
       t.green_id,
       g.green_name,
       t.location,
       t.certify_date,
       t.rejuvenate_count,
       CASE WHEN t.tree_age >= 500 THEN '一级古树（500 年以上）'
            WHEN t.tree_age >= 300 THEN '二级古树（300—499 年）'
            WHEN t.tree_age >= 100 THEN '三级古树（100—299 年）'
            ELSE '后续资源（100 年以下）' END AS age_grade
FROM ancient_tree t
LEFT JOIN green_space g ON t.green_id = g.green_id;

CREATE OR REPLACE VIEW v_plant_config_detail AS
SELECT c.config_id,
       g.green_name,
       p.plant_name,
       p.family,
       p.habit,
       c.plant_num,
       c.plant_area,
       c.plant_date,
       c.growth_status
FROM plant_config c
JOIN green_space g     ON c.green_id = g.green_id
JOIN plant_category p  ON c.plant_type_id = p.plant_type_id;

-- ============ L2 养护工单与作业 ============
CREATE OR REPLACE VIEW v_order_progress AS
SELECT o.order_id,
       g.green_name,
       g.maintain_level,
       t.team_name,
       o.work_type,
       o.dispatch_at,
       o.due_at,
       o.finish_at,
       o.order_status,
       CASE WHEN o.finish_at IS NULL AND NOW() > o.due_at
            THEN TIMESTAMPDIFF(HOUR, o.due_at, NOW()) ELSE 0 END AS overdue_hours,
       o.accept_result,
       o.rework_seq
FROM work_order o
JOIN green_space g ON o.green_id = g.green_id
JOIN team t        ON o.team_id = t.team_id;

CREATE OR REPLACE VIEW v_team_order_performance AS
SELECT t.team_id,
       t.team_name,
       COUNT(o.order_id) AS order_cnt,
       SUM(CASE WHEN o.order_status = '已验收' THEN 1 ELSE 0 END) AS accepted_cnt,
       ROUND(SUM(CASE WHEN o.order_status = '已验收' THEN 1 ELSE 0 END) / NULLIF(COUNT(o.order_id), 0) * 100, 1) AS accept_rate,
       ROUND(AVG(CASE WHEN o.finish_at IS NOT NULL
                      THEN TIMESTAMPDIFF(HOUR, o.dispatch_at, o.finish_at) END), 1) AS avg_finish_hours
FROM team t
LEFT JOIN work_order o ON t.team_id = o.team_id
GROUP BY t.team_id, t.team_name;

CREATE OR REPLACE VIEW v_material_stock_warning AS
SELECT m.material_id,
       m.material_name,
       m.category,
       m.unit,
       m.stock_qty,
       m.safety_stock,
       ROUND(m.stock_qty - m.safety_stock, 2) AS gap,
       CASE WHEN m.stock_qty = 0 THEN '已断货'
            WHEN m.stock_qty < m.safety_stock THEN '低于安全库存'
            ELSE '正常' END AS stock_status
FROM material m
WHERE m.stock_qty < m.safety_stock;

CREATE OR REPLACE VIEW v_work_hours_monthly AS
SELECT DATE_FORMAT(r.start_at, '%Y-%m') AS ym,
       t.team_name,
       COUNT(r.record_id) AS record_cnt,
       ROUND(SUM(r.work_hours), 1) AS total_hours,
       ROUND(AVG(r.work_hours), 1) AS avg_hours,
       RANK() OVER (PARTITION BY DATE_FORMAT(r.start_at, '%Y-%m') ORDER BY SUM(r.work_hours) DESC) AS hours_rank
FROM work_record r
JOIN work_order o ON r.order_id = o.order_id
JOIN team t       ON o.team_id = t.team_id
GROUP BY DATE_FORMAT(r.start_at, '%Y-%m'), t.team_name;

-- ============ L3 病虫害监测与防治 ============
CREATE OR REPLACE VIEW v_pest_trend AS
SELECT DATE_FORMAT(m.monitor_at, '%Y-%m') AS ym,
       p.pest_name,
       p.harm_level,
       COUNT(*) AS monitor_cnt,
       ROUND(SUM(COALESCE(m.occur_area, 0)), 2) AS total_area,
       SUM(COALESCE(m.plant_count, 0)) AS total_plants,
       SUM(CASE WHEN m.harm_degree = '重' THEN 1 ELSE 0 END) AS heavy_cnt
FROM pest_monitor m
JOIN pest_category p ON m.pest_id = p.pest_id
GROUP BY DATE_FORMAT(m.monitor_at, '%Y-%m'), p.pest_name, p.harm_level;

CREATE OR REPLACE VIEW v_pest_control_effect AS
SELECT c.control_id,
       m.monitor_id,
       g.green_name,
       pc.pest_name,
       c.method,
       pe.pesticide_name,
       c.dosage,
       c.dilution,
       c.safety_interval,
       c.work_at,
       c.effect,
       DATEDIFF(NOW(), DATE(c.work_at)) AS days_after_work
FROM pest_control c
JOIN pest_monitor  m  ON c.monitor_id = m.monitor_id
JOIN green_space   g  ON m.green_id = g.green_id
JOIN pest_category pc ON m.pest_id = pc.pest_id
LEFT JOIN pesticide pe ON c.pesticide_id = pe.pesticide_id;

CREATE OR REPLACE VIEW v_pest_high_risk_green AS
SELECT g.green_id,
       g.green_name,
       g.maintain_level,
       COUNT(m.monitor_id) AS monitor_cnt,
       SUM(CASE WHEN m.harm_degree = '重' THEN 1 ELSE 0 END) AS heavy_cnt,
       ROUND(SUM(COALESCE(m.occur_area, 0)), 2) AS total_area
FROM pest_monitor m
JOIN green_space g ON m.green_id = g.green_id
GROUP BY g.green_id, g.green_name, g.maintain_level
HAVING SUM(CASE WHEN m.harm_degree = '重' THEN 1 ELSE 0 END) >= 1
ORDER BY heavy_cnt DESC, total_area DESC;

-- ============ L4 灌溉与设施运行 ============
CREATE OR REPLACE VIEW v_green_water_usage AS
SELECT g.green_id,
       g.green_name,
       g.maintain_level,
       COUNT(r.irr_id) AS irrigate_cnt,
       ROUND(SUM(r.water_volume), 2) AS total_volume,
       ROUND(SUM(CASE WHEN r.water_source = '再生水' THEN r.water_volume ELSE 0 END), 2) AS reclaimed_volume,
       ROUND(SUM(CASE WHEN r.water_source = '再生水' THEN r.water_volume ELSE 0 END)
             / NULLIF(SUM(r.water_volume), 0) * 100, 1) AS reclaimed_rate
FROM green_space g
LEFT JOIN irrigation_facility f ON f.green_id = g.green_id
LEFT JOIN irrigation_record r   ON r.facility_id = f.facility_id
GROUP BY g.green_id, g.green_name, g.maintain_level;

CREATE OR REPLACE VIEW v_facility_status AS
SELECT f.facility_id,
       f.facility_type,
       g.green_name,
       f.cover_area,
       f.status,
       (SELECT COUNT(*) FROM facility_inspect i
         WHERE i.facility_id = f.facility_id AND i.finish_at IS NULL) AS open_fault_cnt
FROM irrigation_facility f
JOIN green_space g ON f.green_id = g.green_id;

CREATE OR REPLACE VIEW v_inspect_repair_cost AS
SELECT DATE_FORMAT(i.inspect_at, '%Y-%m') AS ym,
       f.facility_type,
       COUNT(*) AS inspect_cnt,
       SUM(CASE WHEN i.handle_type = '转维修' THEN 1 ELSE 0 END) AS repair_cnt,
       ROUND(SUM(i.repair_cost), 2) AS total_cost,
       ROUND(AVG(NULLIF(i.repair_cost, 0)), 2) AS avg_cost
FROM facility_inspect i
JOIN irrigation_facility f ON i.facility_id = f.facility_id
GROUP BY DATE_FORMAT(i.inspect_at, '%Y-%m'), f.facility_type;

-- ============ L5 公众服务与认建认养 ============
CREATE OR REPLACE VIEW v_adopt_publicity AS
SELECT a.agreement_id,
       ap.apply_id,
       ap.applicant_type,
       ap.applicant_name,
       CONCAT(LEFT(ap.contact, 3), '****', RIGHT(ap.contact, 2)) AS contact_masked,
       ap.target_type,
       ap.target_id,
       ap.adopt_years,
       a.agreement_amount,
       a.sign_at,
       a.public_status
FROM adopt_agreement a
JOIN adopt_apply ap ON a.apply_id = ap.apply_id;

CREATE OR REPLACE VIEW v_perform_progress AS
SELECT a.agreement_id,
       ap.applicant_name,
       ap.adopt_years,
       a.perform_cycle,
       CASE a.perform_cycle WHEN '年' THEN ap.adopt_years * 1 ELSE ap.adopt_years * 4 END AS due_periods,
       COUNT(p.perform_id) AS done_periods,
       ROUND(COUNT(p.perform_id) / NULLIF(CASE a.perform_cycle WHEN '年' THEN ap.adopt_years * 1
                                                              ELSE ap.adopt_years * 4 END, 0) * 100, 1) AS finish_rate
FROM adopt_agreement a
JOIN adopt_apply ap ON a.apply_id = ap.apply_id
LEFT JOIN perform_record p ON p.agreement_id = a.agreement_id
GROUP BY a.agreement_id, ap.applicant_name, ap.adopt_years, a.perform_cycle;

CREATE OR REPLACE VIEW v_feedback_handling AS
SELECT f.feedback_id,
       f.fb_type,
       f.location_desc,
       f.fb_at,
       f.handle_status,
       f.reply_at,
       CASE WHEN f.reply_at IS NOT NULL THEN TIMESTAMPDIFF(HOUR, f.fb_at, f.reply_at) END AS reply_hours,
       u.real_name AS handler_name
FROM public_feedback f
LEFT JOIN sys_user u ON f.handler_id = u.user_id;

CREATE OR REPLACE VIEW v_user_login AS
SELECT u.user_id,
       u.username,
       u.real_name,
       u.phone,
       r.role_code,
       r.role_name,
       u.is_locked,
       u.fail_count,
       u.last_login_at
FROM sys_user u
JOIN sys_role r ON u.role_code = r.role_code;