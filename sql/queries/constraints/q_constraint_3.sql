USE garden_maintenance;
SELECT '5. 已验收工单回退为作业中：期望状态机触发器拒绝' AS 验证项;
UPDATE work_order SET order_status='作业中' WHERE order_id='WO2026100101';
SELECT '6. 反馈已办结但无回复：期望 CHECK 拒绝' AS 验证项;
INSERT INTO public_feedback (feedback_id, reporter, contact, fb_type, location_desc, fb_at, handle_status)
VALUES ('FB_BAD_01', '测试', '13900000001', '其他', '测试位置', '2026-11-25 09:00:00', '已办结');
