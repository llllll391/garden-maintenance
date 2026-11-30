USE garden_maintenance;
CALL sp_green_ledger(2026, @gc, @ga, @tc);
SELECT @gc AS 绿地数, @ga AS 绿地总面积, @tc AS 古树数;
CALL sp_order_overdue(24, 8, @oc);
SELECT @oc AS 超期工单总数;
CALL sp_adopt_publicity(5);