USE garden_maintenance;
SELECT '3. 协议金额大于申请金额：期望触发器拒绝' AS 验证项;
INSERT INTO adopt_agreement (agreement_id, apply_id, sign_at, agreement_amount, perform_cycle, public_status)
VALUES ('AG_BAD_01', 'AD20260101', '2026-11-20', 99999.00, '年', '未公示');
SELECT '4. 认养对象编号不存在：期望多态触发器拒绝' AS 验证项;
INSERT INTO adopt_apply (apply_id, applicant_type, applicant_name, contact, target_type, target_id, adopt_years, apply_amount, apply_at, audit_status)
VALUES ('AD_BAD_01', '个人', '测试用户', '13900000000', '绿地', 'G999', 1, 1000.00, '2026-11-25 10:00:00', '待审核');
