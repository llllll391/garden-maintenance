USE garden_maintenance;
SELECT '1. 验收时间早于派单时间：期望 CHECK 拒绝' AS 验证项;
INSERT INTO work_order (order_id, green_id, work_type, dispatch_at, due_at, finish_at, team_id, order_status)
VALUES ('WO_BAD_01', 'G001', '修剪', '2026-11-01 08:00:00', '2026-11-03 18:00:00', '2026-10-30 10:00:00', 'TM01', '已完工');
SELECT '2. 物料出库超过库存：期望触发器拒绝' AS 验证项;
INSERT INTO material_consume (record_id, material_id, qty, unit, unit_price)
VALUES ('WR2026100101', 'MT03', 99999.00, 'kg', 2.40);
