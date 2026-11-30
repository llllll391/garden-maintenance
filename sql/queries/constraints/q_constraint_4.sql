USE garden_maintenance;
SELECT '7. 同一协议同一期次重复履约：期望唯一约束拒绝' AS 验证项;
INSERT INTO perform_record (perform_id, agreement_id, period_no, perform_at, perform_type, confirmer_id)
VALUES ('PR_BAD_01', 'AG20260101', 1, '2026-11-26', '资金', 7);
SELECT '8. 化学防治未指定药剂：期望触发器拒绝' AS 验证项;
INSERT INTO pest_control (control_id, monitor_id, method, pesticide_id, work_at, work_org)
VALUES ('PC_BAD_01', 'PM2026060101', '化学', NULL, '2026-11-26 08:00:00', '测试单位');
